import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import '../../features/gallery/providers/gallery_provider.dart';
import '../../theme/app_theme.dart';

enum GalleryViewType { all, albums }

class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  GalleryViewType _viewType = GalleryViewType.all;

  @override
  Widget build(BuildContext context) {
    final galleryState = ref.watch(galleryProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Medya Galerisi', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _tabBtn(GalleryViewType.all, Icons.photo_rounded, 'Tümü'),
                _tabBtn(GalleryViewType.albums, Icons.photo_album_rounded, 'Albüm'),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
            onPressed: () => ref.read(galleryProvider.notifier).refresh(),
          )
        ],
      ),
      body: galleryState.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryPurple)),
        error: (err, _) => Center(child: Text('Hata: $err', style: const TextStyle(color: Colors.red))),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('Medya dosyası bulunamadı. Lütfen ayarlardan izinleri kontrol edin.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54)));
          }
          if (_viewType == GalleryViewType.albums) {
            return _buildAlbums(items);
          }
          return _buildGrid(items);
        },
      ),
    );
  }

  Widget _tabBtn(GalleryViewType type, IconData icon, String label) {
    final selected = _viewType == type;
    return GestureDetector(
      onTap: () => setState(() => _viewType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accentNeon.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: selected ? AppTheme.accentNeon : Colors.white54),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: selected ? AppTheme.accentNeon : Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(List<AssetEntity> items) {
    return GridView.builder(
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
        return _buildGridItem(context, item, index, items);
      },
    );
  }

  Widget _buildGridItem(BuildContext context, AssetEntity item, int index, List<AssetEntity> all) {
    return GestureDetector(
      onTap: () async {
        final result = await context.push('/gallery_viewer', extra: {'items': all, 'index': index});
        if (result == true && context.mounted) {
          ref.read(galleryProvider.notifier).refresh();
        }
      },
      onLongPress: () => _showMediaOptions(context, item),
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
  }

  Widget _buildAlbums(List<AssetEntity> items) {
    final Map<String, List<AssetEntity>> albums = {};
    for (var item in items) {
      String folderName = "Cihaz Ana Dizini";
      if (item.relativePath != null && item.relativePath!.isNotEmpty) {
        final parts = item.relativePath!.split('/').where((s) => s.trim().isNotEmpty).toList();
        if (parts.isNotEmpty) {
          folderName = parts.last;
        }
      }
      albums.putIfAbsent(folderName, () => []).add(item);
    }
    final albumKeys = albums.keys.toList()..sort((a, b) => a.compareTo(b));

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.0,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: albumKeys.length,
      itemBuilder: (context, index) {
        final albumName = albumKeys[index];
        final albumItems = albums[albumName]!;
        final cover = albumItems.first;

        return GestureDetector(
          onTap: () async {
            context.push('/album_detail', extra: {
              'title': albumName,
              'items': albumItems,
            });
          },
          onLongPress: () => _showMediaOptions(context, cover), 
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AssetEntityImage(
                  cover,
                  isOriginal: false,
                  thumbnailSize: const ThumbnailSize.square(400),
                  fit: BoxFit.cover,
                ),
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withValues(alpha: 0.85), Colors.transparent],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(albumName.replaceAll('-', ' / '), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('${albumItems.length} Öğe', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMediaOptions(BuildContext context, AssetEntity item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkBackground,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: Colors.white),
              title: const Text('Yeniden Adlandır', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _showRenameDialog(context, item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
              title: const Text('Sil', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteDialog(context, item);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameDialog(BuildContext context, AssetEntity item) async {
    final title = item.title ?? 'Adsız';
    final originalName = p.basenameWithoutExtension(title);
    final ext = p.extension(title);
    final controller = TextEditingController(text: originalName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkBackground,
        title: const Text('Yeniden Adlandır', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Yeni ad...',
            hintStyle: const TextStyle(color: Colors.white54),
            suffixText: ext,
            suffixStyle: const TextStyle(color: Colors.white54),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.primaryPurple)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.accentNeon)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentNeon),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != originalName) {
                final file = await item.file;
                if (file != null) {
                  final newPath = p.join(p.dirname(file.path), newName + ext);
                  try {
                    file.renameSync(newPath);
                    ref.read(galleryProvider.notifier).refresh();
                  } catch (_) {}
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, AssetEntity item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkBackground,
        title: const Text('Sil', style: TextStyle(color: Colors.redAccent)),
        content: const Text('Bu dosyayı cihazınızdan kalıcı olarak silmek istediğinize emin misiniz?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              try {
                await PhotoManager.editor.deleteWithIds([item.id]);
                ref.read(galleryProvider.notifier).refresh();
              } catch (_) {}
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Evet, Sil', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

