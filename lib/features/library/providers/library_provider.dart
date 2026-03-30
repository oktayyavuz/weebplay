import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/video_model.dart';
import '../../../core/services/scanner_service.dart';
import '../../../core/services/permission_service.dart';

class LibraryNotifier extends AsyncNotifier<List<VideoModel>> {
  @override
  FutureOr<List<VideoModel>> build() async {
    
    _scanStream();
    return [];
  }

  Future<void> _scanStream() async {
    final hasPermission = await PermissionService.requestStoragePermissions();
    if (!hasPermission) {
      throw Exception('Depolama erişim izni verilmedi. Lütfen sistem ayarlarından izin verin.');
    }

    
    await for (final batch in ScannerService.streamDeviceVideos()) {
      state = AsyncValue.data(batch);
    }
  }

  Future<void> scanVideos() async {
    state = const AsyncValue.loading();
    await _scanStream();
  }
}

final libraryProvider = AsyncNotifierProvider<LibraryNotifier, List<VideoModel>>(() {
  return LibraryNotifier();
});

