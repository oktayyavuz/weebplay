import 'package:hive_flutter/hive_flutter.dart';

class DBService {
  static const String _progressBox = 'video_progress';
  static const String _libraryBox = 'library_cache';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_progressBox);
    await Hive.openBox(_libraryBox);
  }

  static Future<void> saveLibraryCache(List<dynamic> videos) async {
    final box = Hive.box(_libraryBox);
    await box.put('all_videos', videos);
  }

  static List<dynamic>? getLibraryCache() {
    if (!Hive.isBoxOpen(_libraryBox)) return null;
    final box = Hive.box(_libraryBox);
    return box.get('all_videos') as List<dynamic>?;
  }

  static Future<void> saveProgress(String videoPath, int progressMs, int durationMs) async {
    final box = Hive.box(_progressBox);
    await box.put(videoPath, {
      'progress': progressMs,
      'duration': durationMs,
      'lastWatched': DateTime.now().millisecondsSinceEpoch,
    });
  }

  static Map<dynamic, dynamic>? getProgress(String videoPath) {
    if (!Hive.isBoxOpen(_progressBox)) return null;
    final box = Hive.box(_progressBox);
    final data = box.get(videoPath);
    if (data == null) return null;
    return data as Map<dynamic, dynamic>;
  }
}

