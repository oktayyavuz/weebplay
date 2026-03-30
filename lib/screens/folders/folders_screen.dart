import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:typed_data';
import '../../features/library/providers/library_provider.dart';
import '../../core/services/scanner_service.dart';
import '../../core/services/thumbnail_service.dart';
import '../../core/models/video_model.dart';
import '../../theme/app_theme.dart';

class FoldersScreen extends ConsumerStatefulWidget {
  const FoldersScreen({super.key});

  @override
  ConsumerState<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends ConsumerState<FoldersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    final libraryState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Gelişmiş Klasörler', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accentNeon,
          labelColor: AppTheme.accentNeon,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: 'Fiziksel', icon: Icon(Icons.folder_shared_rounded)),
            Tab(text: 'Anime / Dizi', icon: Icon(Icons.auto_awesome_mosaic_rounded)),
          ],
        ),
      ),
      body: libraryState.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.primaryPurple)),
        error: (err, _) => Center(child: Text('Hata: $err', style: const TextStyle(color: Colors.red))),
        data: (videos) {
          if (videos.isEmpty) return const Center(child: Text('Medya Bulunamadı', style: TextStyle(color: Colors.white54)));

          return TabBarView(
            controller: _tabController,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildPhysicalFolders(videos),
              _buildVirtualFolders(videos),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPhysicalFolders(List<VideoModel> videos) {
    
    final Map<String, List<VideoModel>> folders = {};
    for (var v in videos) {
      final dirPath = v.path.substring(0, v.path.lastIndexOf('/'));
      folders.putIfAbsent(dirPath, () => []).add(v);
    }

    final sortedKeys = folders.keys.toList()..sort();

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: sortedKeys.length,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        final path = sortedKeys[index];
        final folderName = path.split('/').last;
        final dirVideos = folders[path]!;
        final first = dirVideos.first;

        return GestureDetector(
          onTap: () {
            
            context.push('/physical_folder', extra: {
              'folderName': folderName,
              'folderPath': path,
              'videos': dirVideos,
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.glassBorder, width: 1),
            ),
            child: Row(
              children: [
                
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 70,
                    height: 50,
                    child: FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(first.path),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Image.memory(snapshot.data!, fit: BoxFit.cover);
                        }
                        return Container(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.3),
                          child: const Icon(Icons.folder_open_rounded, color: AppTheme.primaryPurple, size: 26),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(folderName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(path, style: const TextStyle(color: Colors.white38, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${dirVideos.length} Dosya', style: const TextStyle(color: AppTheme.accentNeon, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVirtualFolders(List<VideoModel> videos) {
    
    final groups = ScannerService.buildVirtualGroups(videos);
    final groupKeys = groups.keys.toList()..sort();

    if (groupKeys.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.movie_filter_outlined, size: 64, color: Colors.white.withValues(alpha: 0.2)),
            const SizedBox(height: 16),
            const Text('Anime/Dizi Grubu Bulunamadı', style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 8),
            const Text('Aynı isimli 2+ video veya 20dk+ uzunlukta\nvidyo olduğunda burada görünecek.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
      );
    }

    
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      itemCount: groupKeys.length,
      itemBuilder: (context, index) {
        final groupName = groupKeys[index];
        final groupVideos = groups[groupName]!;
        final first = groupVideos.first;
        
        
        final seasons = groupVideos.map((v) => v.season ?? 1).toSet().length;
        final hasMultipleSeasons = seasons > 1;

        return GestureDetector(
          onTap: () => context.push('/folder_detail/${Uri.encodeComponent(groupName)}'),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Row(
              children: [
                
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(18), bottomLeft: Radius.circular(18)),
                  child: SizedBox(
                    width: 100,
                    height: 72,
                    child: FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(first.path),
                      builder: (ctx, snap) {
                        if (snap.hasData) return Image.memory(snap.data!, fit: BoxFit.cover);
                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppTheme.primaryPurple.withValues(alpha: 0.4), AppTheme.accentNeon.withValues(alpha: 0.1)],
                            ),
                          ),
                          child: const Icon(Icons.auto_awesome_mosaic_rounded, color: Colors.white54, size: 30),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(groupName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(Icons.play_circle_outline_rounded, size: 14, color: AppTheme.accentNeon),
                            const SizedBox(width: 4),
                            Text('${groupVideos.length} Bölüm', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            if (hasMultipleSeasons) ...[
                              const SizedBox(width: 10),
                              const Icon(Icons.layers_rounded, size: 14, color: AppTheme.primaryPurple),
                              const SizedBox(width: 4),
                              Text('$seasons Sezon', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.chevron_right_rounded, color: Colors.white38),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

