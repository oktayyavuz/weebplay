import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:typed_data';
import '../../features/library/providers/library_provider.dart';
import '../../core/services/thumbnail_service.dart';
import '../../core/models/video_model.dart';
import '../../theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

class FolderDetailScreen extends ConsumerStatefulWidget {
  final String groupName;

  const FolderDetailScreen({super.key, required this.groupName});

  @override
  ConsumerState<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends ConsumerState<FolderDetailScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  Map<int, List<VideoModel>> _seasonMap = {};
  List<int> _seasonKeys = [];
  bool _initializedTabs = false;

  @override
  Widget build(BuildContext context) {
    final libraryState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: Text(widget.groupName, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: libraryState.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryPurple)),
        error: (err, _) => Center(child: Text('Hata: $err', style: const TextStyle(color: Colors.red))),
        data: (videos) {
          final groupVideos = videos.where((v) => v.groupName == widget.groupName).toList();
          if (groupVideos.isEmpty) return const Center(child: Text('Bölüm Bulunamadı', style: TextStyle(color: Colors.white54)));

          
          groupVideos.sort((a, b) => (a.episode ?? 0).compareTo(b.episode ?? 0));

          _seasonMap = {};
          for (var v in groupVideos) {
            final int s = v.season ?? 1; 
            _seasonMap.putIfAbsent(s, () => []).add(v);
          }
          
          _seasonKeys = _seasonMap.keys.toList()..sort();

          if (!_initializedTabs || _tabController.length != _seasonKeys.length) {
            _tabController = TabController(length: _seasonKeys.length, vsync: this);
            _initializedTabs = true;
          }

          if (_seasonKeys.length <= 1) {
            
            return _buildEpisodeList(_seasonMap[_seasonKeys.first] ?? []);
          } else {
            return Column(
              children: [
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: AppTheme.accentNeon,
                  labelColor: AppTheme.accentNeon,
                  unselectedLabelColor: Colors.white54,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  tabs: _seasonKeys.map((s) => Tab(text: 'Sezon $s')).toList(),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    physics: const BouncingScrollPhysics(),
                    children: _seasonKeys.map((s) => _buildEpisodeList(_seasonMap[s]!)).toList(),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildEpisodeList(List<VideoModel> episodes) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final ep = episodes[index];
        final durText = ep.duration > 0 ? '${(ep.duration / 60000).toStringAsFixed(1)} dk' : '';
        double progressPercent = 0.0;
        if (ep.duration > 0) {
          progressPercent = ep.progress / ep.duration;
        }

        return Card(
          color: AppTheme.glassWhite,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.glassBorder, width: 1),
          ),
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 60, height: 40,
                    child: FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(ep.path),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Image.memory(snapshot.data!, fit: BoxFit.cover);
                        }
                        return Container(color: AppTheme.primaryPurple.withValues(alpha: 0.3));
                      },
                    ),
                  ),
                ),
                const Icon(Icons.play_arrow_rounded, color: Colors.white),
                  ],
                ),
                title: Text(ep.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Bölüm ${ep.episode ?? '?'} ${durText.isNotEmpty ? '• $durText' : ''}', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                trailing: const Icon(Icons.more_vert_rounded, color: Colors.white54),
                onTap: () {
                  context.push('/video_player', extra: ep);
                },
                onLongPress: () {
                  _showVideoOptions(context, ep);
                },
              ),
              if (progressPercent > 0)
                ClipRRect(
                  borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    backgroundColor: Colors.transparent,
                    color: AppTheme.accentNeon,
                    minHeight: 3,
                  ),
                ),
            ],
          ),
        );
      },
    );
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
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('İsim başarıyla değiştirildi.'), backgroundColor: Colors.green),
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
        content: const Text('Bu video dosyasını cihazınızdan kalıcı olarak silmek istediğinize emin misiniz?', style: TextStyle(color: Colors.white70)),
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
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Video silindi.'), backgroundColor: Colors.redAccent),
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
}

