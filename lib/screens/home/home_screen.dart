import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:typed_data';
import '../../core/services/thumbnail_service.dart';
import '../../features/library/providers/library_provider.dart';
import '../../core/models/video_model.dart';
import '../../theme/app_theme.dart';

enum SortMode { name, date, size, episode }
enum ViewMode { grid, list }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  SortMode _sortMode = SortMode.name;
  ViewMode _viewMode = ViewMode.list;

  List<MapEntry<String, List<VideoModel>>> _sortedGroups(Map<String, List<VideoModel>> grouped) {
    final entries = grouped.entries.toList();
    switch (_sortMode) {
      case SortMode.name:
        entries.sort((a, b) => a.key.compareTo(b.key));
      case SortMode.date:
        entries.sort((a, b) {
          final aDate = a.value.map((v) => v.lastWatched ?? DateTime(0)).reduce((x, y) => x.isAfter(y) ? x : y);
          final bDate = b.value.map((v) => v.lastWatched ?? DateTime(0)).reduce((x, y) => x.isAfter(y) ? x : y);
          return bDate.compareTo(aDate);
        });
      case SortMode.size:
        entries.sort((a, b) {
          final aSize = a.value.fold<int>(0, (s, v) => s + v.sizeBytes);
          final bSize = b.value.fold<int>(0, (s, v) => s + v.sizeBytes);
          return bSize.compareTo(aSize);
        });
      case SortMode.episode:
        entries.sort((a, b) => b.value.length.compareTo(a.value.length));
    }
    return entries;
  }

  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.darkBackground,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text('Sıralama Ölçütü', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            ),
            _sortTile(SortMode.name, Icons.sort_by_alpha_rounded, 'İsme Göre (A-Z)'),
            _sortTile(SortMode.date, Icons.history_rounded, 'Son İzlenmeye Göre'),
            _sortTile(SortMode.size, Icons.storage_rounded, 'Boyuta Göre'),
            _sortTile(SortMode.episode, Icons.format_list_numbered_rounded, 'Bölüm Sayısına Göre'),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _sortTile(SortMode mode, IconData icon, String label) {
    final selected = _sortMode == mode;
    return ListTile(
      leading: Icon(icon, color: selected ? AppTheme.accentNeon : Colors.white54),
      title: Text(label, style: TextStyle(color: selected ? AppTheme.accentNeon : Colors.white)),
      trailing: selected ? const Icon(Icons.check_circle_rounded, color: AppTheme.accentNeon) : null,
      onTap: () {
        setState(() => _sortMode = mode);
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final libraryState = ref.watch(libraryProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        title: const Text('Akıllı Kütüphane', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          
          IconButton(
            icon: const Icon(Icons.sort_rounded, color: Colors.white70),
            tooltip: 'Sırala',
            onPressed: _showSortMenu,
          ),
          
          IconButton(
            icon: Icon(
              _viewMode == ViewMode.grid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: AppTheme.accentNeon,
            ),
            tooltip: _viewMode == ViewMode.grid ? 'Liste Görünümü' : 'Grid Görünümü',
            onPressed: () => setState(() => _viewMode = _viewMode == ViewMode.grid ? ViewMode.list : ViewMode.grid),
          ),
          
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
            onPressed: () => ref.read(libraryProvider.notifier).scanVideos(),
          ),
        ],
      ),
      body: libraryState.when(
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.primaryPurple),
              SizedBox(height: 16),
              Text('Taranıyor... Bulunan videolar hemen görünecek', style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.folder_off_rounded, size: 64, color: Colors.redAccent),
                const SizedBox(height: 16),
                Text('Erişim Hatası', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(err.toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => ref.read(libraryProvider.notifier).scanVideos(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPurple,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.security),
                  label: const Text('İzin Ver ve Yeniden Dene'),
                )
              ],
            ),
          ),
        ),
        data: (videos) {
          if (videos.isEmpty) return _buildEmptyState();

          final Map<String, List<VideoModel>> groupedVideos = {};
          final List<VideoModel> recentVideos = [];

          for (var v in videos) {
            groupedVideos.putIfAbsent(v.groupName, () => []).add(v);
            if (v.lastWatched != null) recentVideos.add(v);
          }

          recentVideos.sort((a, b) => b.lastWatched!.compareTo(a.lastWatched!));
          final sorted = _sortedGroups(groupedVideos);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              
              if (recentVideos.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text('Son İzlenenler', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                      ),
                      SizedBox(
                        height: 180,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: recentVideos.take(10).length,
                          itemBuilder: (context, index) => _buildRecentCard(context, recentVideos[index]),
                        ),
                      ),
                      const Divider(color: AppTheme.glassBorder, height: 24),
                    ],
                  ),
                ),

              
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Text('${videos.length} Video • ${sorted.length} Grup', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                      const Spacer(),
                      Text(_sortLabel(), style: const TextStyle(color: AppTheme.accentNeon, fontSize: 12)),
                    ],
                  ),
                ),
              ),

              
              if (_viewMode == ViewMode.list)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final entry = sorted[index];
                        return _buildListRow(context, entry.key, entry.value);
                      },
                      childCount: sorted.length,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.70,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final entry = sorted[index];
                        return _buildGlassCard(context, entry.key, entry.value.length);
                      },
                      childCount: sorted.length,
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }

  String _sortLabel() {
    switch (_sortMode) {
      case SortMode.name: return 'İsme Göre';
      case SortMode.date: return 'Tarihe Göre';
      case SortMode.size: return 'Boyuta Göre';
      case SortMode.episode: return 'Bölüm Sayısına Göre';
    }
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.video_library_rounded, size: 80, color: AppTheme.glassBorder),
          SizedBox(height: 16),
          Text('Kütüphane Boş', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white70)),
          SizedBox(height: 8),
          Text('Cihazınızda desteklenen video dosyası bulunamadı.', style: TextStyle(color: Colors.white54), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  
  Widget _buildListRow(BuildContext context, String groupName, List<VideoModel> videos) {
    final first = videos.first;
    final totalSizeMb = (videos.fold<int>(0, (s, v) => s + v.sizeBytes) / 1048576).toStringAsFixed(0);

    
    final watchedVideos = videos.where((v) => v.duration > 0 && v.progress > 0);
    double groupProgress = 0.0;
    if (watchedVideos.isNotEmpty) {
      final best = watchedVideos.reduce((a, b) => (a.progress / a.duration) > (b.progress / b.duration) ? a : b);
      groupProgress = (best.progress / best.duration).clamp(0.0, 1.0);
    }

    return GestureDetector(
      onTap: () => context.push('/folder_detail/${Uri.encodeComponent(groupName)}'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: groupProgress > 0 ? EdgeInsets.zero : const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: groupProgress > 0
                  ? const BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14))
                  : BorderRadius.circular(14),
              border: Border.all(color: AppTheme.glassBorder),
            ),
            child: Row(
              children: [
                
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 80,
                    height: 56,
                    child: FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(first.path),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Image.memory(snapshot.data!, fit: BoxFit.cover);
                        }
                        return Container(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.3),
                          child: const Icon(Icons.movie_rounded, color: Colors.white54, size: 28),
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
                      Text(groupName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text('${videos.length} Bölüm  •  $totalSizeMb MB', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
          
          if (groupProgress > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              height: 3,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14)),
              ),
              child: LinearProgressIndicator(
                value: groupProgress,
                backgroundColor: Colors.white12,
                color: Colors.redAccent,
                minHeight: 3,
              ),
            ),
        ],
      ),
    );
  }

  
  Widget _buildRecentCard(BuildContext context, VideoModel video) {
    double progressPercent = video.duration > 0 ? video.progress / video.duration : 0.0;

    return GestureDetector(
      onTap: () => context.push('/video_player', extra: video),
      child: Container(
        width: 250,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.glassWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.glassBorder, width: 1),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(video.path),
                      builder: (context, snapshot) {
                        if (snapshot.hasData) {
                          return Stack(fit: StackFit.expand, children: [
                            Image.memory(snapshot.data!, fit: BoxFit.cover),
                            Container(color: Colors.black.withValues(alpha: 0.3)),
                          ]);
                        }
                        return Container(color: AppTheme.primaryPurple.withValues(alpha: 0.2));
                      },
                    ),
                  ),
                  const Center(child: Icon(Icons.play_circle_fill_rounded, size: 40, color: Colors.white70)),
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withValues(alpha: 0.9), Colors.transparent]),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(video.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: progressPercent, backgroundColor: Colors.white24, color: AppTheme.accentNeon, minHeight: 3),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  
  Widget _buildGlassCard(BuildContext context, String title, int itemCount) {
    
    final libraryState = ref.read(libraryProvider);
    final firstVideoPath = libraryState.whenOrNull(
      data: (videos) => videos.where((v) => v.groupName == title).firstOrNull?.path,
    );

    return GestureDetector(
      onTap: () => context.push('/folder_detail/${Uri.encodeComponent(title)}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.glassWhite,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.glassBorder, width: 1.5),
            ),
            child: Stack(children: [
              Positioned.fill(
                child: firstVideoPath != null
                  ? FutureBuilder<Uint8List?>(
                      future: ThumbnailService.getThumbnail(firstVideoPath),
                      builder: (ctx, snap) {
                        if (snap.hasData && snap.data != null) {
                          return Image.memory(snap.data!, fit: BoxFit.cover);
                        }
                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [AppTheme.primaryPurple.withValues(alpha: 0.15), AppTheme.accentNeon.withValues(alpha: 0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          ),
                          child: Center(child: Icon(Icons.movie_filter_rounded, size: 72, color: AppTheme.primaryPurple.withValues(alpha: 0.5))),
                        );
                      },
                    )
                  : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [AppTheme.primaryPurple.withValues(alpha: 0.15), AppTheme.accentNeon.withValues(alpha: 0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      ),
                      child: Center(child: Icon(Icons.movie_filter_rounded, size: 72, color: AppTheme.primaryPurple.withValues(alpha: 0.5))),
                    ),
              ),
              
              Positioned.fill(child: Container(color: Colors.black.withValues(alpha: 0.3))),
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withValues(alpha: 0.85), Colors.transparent])),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.video_collection_rounded, size: 14, color: AppTheme.accentNeon),
                        const SizedBox(width: 4),
                        Text('$itemCount Bölüm', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      ]),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

