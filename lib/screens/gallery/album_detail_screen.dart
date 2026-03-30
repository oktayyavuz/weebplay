import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/gallery/providers/gallery_provider.dart';

class AlbumDetailScreen extends ConsumerWidget {
  final String title;
  final List<AssetEntity> items;

  const AlbumDetailScreen({super.key, required this.title, required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return const Scaffold(backgroundColor: AppTheme.darkBackground);
    }

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(title.replaceAll('-', ' / '), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(2),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return GestureDetector(
            onTap: () async {
              final result = await context.push('/gallery_viewer', extra: {'items': items, 'index': index});
              if (result == true && context.mounted) {
                ref.read(galleryProvider.notifier).refresh();
                context.pop(); 
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                AssetEntityImage(
                  item,
                  isOriginal: false,
                  thumbnailSize: const ThumbnailSize.square(250),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(color: AppTheme.primaryPurple.withValues(alpha: 0.2)),
                ),
                if (item.type == AssetType.video)
                  const Positioned(bottom: 4, right: 4, child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 20, shadows: [Shadow(blurRadius: 4, color: Colors.black)])),
              ],
            ),
          );
        },
      ),
    );
  }
}

