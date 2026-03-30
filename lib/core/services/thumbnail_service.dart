import 'dart:io';
import 'dart:typed_data';
import 'dart:async';
import 'package:get_thumbnail_video/index.dart';
import 'package:get_thumbnail_video/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';

class ThumbnailService {
  
  static final Map<String, Uint8List?> _memoryCache = {};
  
  
  static String? _cacheDirPath;
  
  
  static final List<_ThumbnailTask> _queue = [];
  static int _activeOperations = 0;
  static const int _maxConcurrent = 2; 

  static void _processQueue() {
    while (_activeOperations < _maxConcurrent && _queue.isNotEmpty) {
      _activeOperations++;
      final task = _queue.removeAt(0);
      _execute(task);
    }
  }

  static Future<void> _execute(_ThumbnailTask task) async {
    try {
      final bytes = await _generateFromDisk(task.videoPath);
      task.completer.complete(bytes);
    } catch (e) {
      task.completer.complete(null);
    } finally {
      _activeOperations--;
      _processQueue();
    }
  }

  static Future<void> init() async {
    final dir = await getTemporaryDirectory();
    final cacheDir = Directory('${dir.path}/video_thumbnails');
    if (!cacheDir.existsSync()) {
      cacheDir.createSync(recursive: true);
    }
    _cacheDirPath = cacheDir.path;
  }

  static Future<Uint8List?> getThumbnail(String videoPath) async {
    if (_cacheDirPath == null) await init();

    
    if (_memoryCache.containsKey(videoPath)) {
      return _memoryCache[videoPath];
    }

    
    final fileName = videoPath.hashCode.toUnsigned(32).toString();
    final file = File('$_cacheDirPath/$fileName.jpg');
    if (file.existsSync()) {
      try {
        final bytes = file.readAsBytesSync();
        if (bytes.isNotEmpty) {
          _memoryCache[videoPath] = bytes;
          return bytes;
        }
      } catch (_) {}
    }

    
    final completer = Completer<Uint8List?>();
    _queue.add(_ThumbnailTask(videoPath: videoPath, completer: completer));
    _processQueue();

    final result = await completer.future;
    
    
    _memoryCache[videoPath] = result;
    
    
    if (result != null) {
      file.writeAsBytes(result).catchError((_) => file);
    }
    
    return result;
  }

  static Future<Uint8List?> _generateFromDisk(String videoPath) async {
    
    if (!File(videoPath).existsSync()) return null;
    
    try {
      final bytes = await VideoThumbnail.thumbnailData(
        video: videoPath,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 320,
        maxHeight: 180,
        quality: 75,
        timeMs: 1000, 
      );
      return bytes;
    } catch (_) {
      return null;
    }
  }

  
  static void clearMemoryCache() {
    _memoryCache.clear();
  }
}

class _ThumbnailTask {
  final String videoPath;
  final Completer<Uint8List?> completer;
  _ThumbnailTask({required this.videoPath, required this.completer});
}

