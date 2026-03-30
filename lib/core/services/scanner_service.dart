import 'dart:io';
import 'dart:async';
import '../models/video_model.dart';
import '../utils/name_parser.dart';
import 'db_service.dart';
import 'notification_service.dart';

class ScannerService {
  static const Duration _minEpisodeDuration = Duration(minutes: 20);
  static const List<String> _videoExtensions = ['.mp4', '.mkv', '.avi', '.webm', '.mov', '.flv', '.3gp'];

  
  static const Set<String> _blocklist = {
    'android', '.thumbnails', 'thumbnails', 'cache', 'temp', 'tmp', 'trash',
    '.trash', 'obb', '.android_secure', 'lost+found', 'system volume information',
    'proc', 'sys', 'data', 'dev', 'music', 'podcasts', 'alarms', 'notifications',
    'ringtones', 'documents', '.idea', '.git', '.gradle', 'node_modules',
    'whatsapp images', 'whatsapp audio', 'whatsapp documents', 'whatsapp voice notes',
    'whatsapp profile photos', 'whatsapp stickers', 'whatsapp animated gifs'
  };

  
  static Stream<List<VideoModel>> streamDeviceVideos() async* {
    List<VideoModel> currentBatch = [];
    int totalFound = 0;
    
    
    final cachedData = DBService.getLibraryCache();
    bool hasCache = false;
    if (cachedData != null && cachedData.isNotEmpty) {
      try {
        final cachedList = cachedData.map((e) => VideoModel.fromJson(Map<dynamic, dynamic>.from(e))).toList();
        yield cachedList;
        hasCache = true;
      } catch (_) {}
    }

    
    if (!hasCache) {
      await NotificationService.showScanningNotification(0);
    }

    final Directory rootDir = Directory('/storage/emulated/0/');
    if (rootDir.existsSync()) {
      final List<Directory> scanTargets = [];

      try {
        
        await for (final entity in rootDir.list(recursive: false, followLinks: false)) {
          if (entity is Directory) {
            final name = entity.path.split('/').last.toLowerCase();
            if (!_blocklist.contains(name) && !name.startsWith('.')) {
              scanTargets.add(entity);
            }
          }
        }
      } catch (_) {}

      DateTime lastYieldTime = DateTime.now();
      
      for (final dir in scanTargets) {
        await for (final video in _scanFolderForVideos(dir)) {
          currentBatch.add(video);
          totalFound++;
          
          final now = DateTime.now();
          
          if (now.difference(lastYieldTime).inSeconds >= 2 || currentBatch.length % 20 == 0) {
            lastYieldTime = now;
            final sorted = List<VideoModel>.from(currentBatch);
            _applySmartSort(sorted);
            yield sorted;
            if (!hasCache) {
              await NotificationService.showScanningNotification(totalFound);
            }
          }
        }
      }
    }

    
    _applySmartSort(currentBatch);
    try {
      final toSave = currentBatch.map((e) => e.toJson()).toList();
      await DBService.saveLibraryCache(toSave);
    } catch (_) {}
    
    yield currentBatch;
    
    if (!hasCache) {
      await NotificationService.showScanCompleteNotification(totalFound);
    }
  }

  
  static Stream<VideoModel> _scanFolderForVideos(Directory dir, {int depth = 0}) async* {
    if (depth > 8) return; 
    
    try {
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        final name = entity.path.split('/').last;
        if (name.startsWith('.')) continue;

        if (entity is Directory) {
          final lName = name.toLowerCase();
          if (_blocklist.contains(lName)) continue;
          yield* _scanFolderForVideos(entity, depth: depth + 1);
        } else if (entity is File) {
          int dotIndex = entity.path.lastIndexOf('.');
          if (dotIndex != -1) {
            final ext = entity.path.substring(dotIndex).toLowerCase();
            if (_videoExtensions.contains(ext)) {
              final video = await _parseFileToModel(entity);
              if (video != null) yield video;
            }
          }
        }
      }
    } catch (_) {}
  }

  
  static Future<VideoModel?> _parseFileToModel(File file) async {
    try {
      final String filename = file.path.split('/').last;
      int size = 0;
      try { size = await file.length(); } catch (_) {}
      
      final parsed = NameParser.parseVideoName(filename);

      final dbData = DBService.getProgress(file.path);
      int progress = 0;
      int duration = 0;
      DateTime? lastWatched;

      if (dbData != null) {
        progress = dbData['progress'] as int;
        duration = dbData['duration'] as int;
        lastWatched = DateTime.fromMillisecondsSinceEpoch(dbData['lastWatched'] as int);
      }

      return VideoModel(
        path: file.path,
        title: parsed['cleanTitle'] ?? filename,
        groupName: parsed['groupName']!,
        season: parsed['season'],
        episode: parsed['episode'],
        sizeBytes: size,
        duration: duration,
        progress: progress,
        lastWatched: lastWatched,
      );
    } catch (_) {
      return null;
    }
  }

  
  static Map<String, List<VideoModel>> buildVirtualGroups(List<VideoModel> all) {
    final Map<String, List<VideoModel>> nameGroups = {};
    for (var v in all) {
      nameGroups.putIfAbsent(v.groupName, () => []).add(v);
    }

    final Map<String, List<VideoModel>> result = {};
    for (final entry in nameGroups.entries) {
      final videos = entry.value;
      if (videos.length >= 2) {
        result[entry.key] = videos;
        continue;
      }
      if (videos.length == 1 && videos[0].duration >= _minEpisodeDuration.inMilliseconds) {
        result[entry.key] = videos;
      }
    }
    return result;
  }

  static void _applySmartSort(List<VideoModel> videos) {
    videos.sort((a, b) {
      int groupCompare = a.groupName.compareTo(b.groupName);
      if (groupCompare != 0) return groupCompare;
      int seasonA = a.season ?? 1;
      int seasonB = b.season ?? 1;
      if (seasonA != seasonB) return seasonA.compareTo(seasonB);
      int epA = a.episode ?? 0;
      int epB = b.episode ?? 0;
      return epA.compareTo(epB);
    });
  }
}

