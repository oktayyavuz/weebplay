import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../../core/services/gallery_scanner_service.dart';

class GalleryNotifier extends AsyncNotifier<List<AssetEntity>> {
  @override
  FutureOr<List<AssetEntity>> build() async {
    return _loadAll();
  }

  Future<List<AssetEntity>> _loadAll() async {
    return await GalleryScannerService.scanMedia();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    final items = await _loadAll();
    state = AsyncValue.data(items);
  }
}

final galleryProvider = AsyncNotifierProvider<GalleryNotifier, List<AssetEntity>>(() {
  return GalleryNotifier();
});

