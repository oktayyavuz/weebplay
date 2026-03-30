import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/thumbnail_service.dart';
import '../../core/models/video_model.dart';
import '../../theme/app_theme.dart';
import '../../features/library/providers/library_provider.dart';

class PhysicalFolderScreen extends ConsumerStatefulWidget {
  final String folderName;
  final String folderPath;
  final List<VideoModel> videos;

  const PhysicalFolderScreen({
    super.key,
    required this.folderName,
    required this.folderPath,
    required this.videos,
  });

  @override
  ConsumerState<PhysicalFolderScreen> createState() => _PhysicalFolderScreenState();
}

class _PhysicalFolderScreenState extends ConsumerState<PhysicalFolderScreen> {
  late List<VideoModel> _currentVideos;

  @override
  void initState() {
    super.initState();
    _currentVideos = List<VideoModel>.from(widget.videos)
      ..sort((a, b) => a.title.compareTo(b.title));
  }

  Future<bool> _checkManagePermission(BuildContext ctx) async {
    if (Platform.isAndroid) {
      final status = await Permission.manageExternalStorage.status;
      if (!status.isGranted) {
        final result = await Permission.manageExternalStorage.request();
        if (!result.isGranted && ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Bu işlem için Tüm Dosyalara Erişim izni gereklidir!')));
        }
        return result.isGranted;
      }
    }
    return true;
  }

  void _showVideoOptions(BuildContext context, VideoModel video) {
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
                _showRenameDialog(context, video);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
              title: const Text('Sil', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteDialog(context, video);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameDialog(BuildContext context, VideoModel video) {
    final originalName = p.basenameWithoutExtension(video.path);
    final ext = p.extension(video.path);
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
                final hasPerm = await _checkManagePermission(ctx);
                if (!hasPerm) {
                  if (ctx.mounted) Navigator.pop(ctx);
                  return;
                }
                final file = File(video.path);
                final newPath = p.join(p.dirname(video.path), newName + ext);
                try {
                  file.renameSync(newPath);
                  ref.read(libraryProvider.notifier).scanVideos();
                  setState(() {
                    _currentVideos.removeWhere((v) => v.path == video.path);
                  });
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Dosya adı değiştirildi.'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Hata: ${e.toString()}'), backgroundColor: Colors.redAccent),
                    );
                  }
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

  void _showDeleteDialog(BuildContext context, VideoModel video) {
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
              final hasPerm = await _checkManagePermission(ctx);
              if (!hasPerm) {
                if (ctx.mounted) Navigator.pop(ctx);
                return;
              }
              try {
                File(video.path).deleteSync();
                ref.read(libraryProvider.notifier).scanVideos();
                setState(() {
                  _currentVideos.removeWhere((v) => v.path == video.path);
                });
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Dosya silindi.'), backgroundColor: Colors.redAccent),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Silinemedi: ${e.toString()}'), backgroundColor: Colors.redAccent),
                  );
                }
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Evet, Sil', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.folderName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text('${_currentVideos.length} Dosya', style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _currentVideos.length,
        itemBuilder: (context, index) {
          final video = _currentVideos[index];
          final durText = video.duration > 0
              ? '${(video.duration / 60000).toStringAsFixed(1)} dk'
              : '';
          final progressPercent = video.duration > 0 ? video.progress / video.duration : 0.0;

          return GestureDetector(
            onTap: () => context.push('/video_player', extra: video),
            onLongPress: () => _showVideoOptions(context, video),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppTheme.glassWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 80,
                            height: 56,
                            child: FutureBuilder<Uint8List?>(
                              future: ThumbnailService.getThumbnail(video.path),
                              builder: (ctx, snap) {
                                if (snap.hasData) return Image.memory(snap.data!, fit: BoxFit.cover);
                                return Container(
                                  color: AppTheme.primaryPurple.withValues(alpha: 0.3),
                                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white54, size: 28),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(video.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              Text(
                                '${(video.sizeBytes / 1048576).toStringAsFixed(1)} MB${durText.isNotEmpty ? '  •  $durText' : ''}',
                                style: const TextStyle(color: Colors.white54, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.more_vert_rounded, color: Colors.white54),
                      ],
                    ),
                  ),
                  if (progressPercent > 0)
                    ClipRRect(
                      borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14)),
                      child: LinearProgressIndicator(value: progressPercent, backgroundColor: Colors.transparent, color: AppTheme.accentNeon, minHeight: 3),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

