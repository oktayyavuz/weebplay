import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:extended_image/extended_image.dart';
import 'package:go_router/go_router.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/video_model.dart';

class GalleryViewerScreen extends StatefulWidget {
  final List<AssetEntity> items;
  final int initialIndex;

  const GalleryViewerScreen({super.key, required this.items, required this.initialIndex});

  @override
  State<GalleryViewerScreen> createState() => _GalleryViewerScreenState();
}

class _GalleryViewerScreenState extends State<GalleryViewerScreen> {
  late ExtendedPageController _pageController;
  late int _currentIndex;
  bool _showUI = true;
  bool _isLoadingVideo = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = ExtendedPageController(initialPage: _currentIndex);
  }

  void _toggleUI() {
    setState(() => _showUI = !_showUI);
  }

  Future<void> _deleteImage() async {
    final item = widget.items[_currentIndex];
    final List<String> result = await PhotoManager.editor.deleteWithIds([item.id]);
    if (result.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medya silindi.', style: TextStyle(color: Colors.white)),
          backgroundColor: Colors.redAccent,
        ),
      );
      if (widget.items.length <= 1) {
        context.pop(true);
      } else {
        setState(() {
          widget.items.removeAt(_currentIndex);
          if (_currentIndex >= widget.items.length) {
            _currentIndex = widget.items.length - 1;
          }
        });
      }
    }
  }

  Future<void> _shareImage() async {
    final item = widget.items[_currentIndex];
    final file = await item.file;
    if (file != null) {
      
      await Share.shareXFiles([XFile(file.path)], text: item.title);
    }
  }

  Future<void> _editImage() async {
    final item = widget.items[_currentIndex];
    final file = await item.file;
    if (file == null) return;

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProImageEditor.file(
          file,
          callbacks: ProImageEditorCallbacks(
            onImageEditingComplete: (Uint8List bytes) async {
              Navigator.pop(context);
              final newEntity = await PhotoManager.editor.saveImage(
                bytes,
                filename: 'WeebEdit_${DateTime.now().millisecondsSinceEpoch}.jpg',
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Düzenlenen görsel galeriye eklendi.'), backgroundColor: Colors.green),
                );
                setState(() {
                  widget.items.insert(_currentIndex, newEntity);
                  _pageController.jumpToPage(_currentIndex);
                });
              }
            },
          ),
          configs: const ProImageEditorConfigs(
            designMode: ImageEditorDesignMode.material,
          ),
        ),
      ),
    );
  }

  Future<void> _playVideo(AssetEntity item) async {
    if (_isLoadingVideo) return; 
    setState(() => _isLoadingVideo = true);
    try {
      final file = await item.file;
      if (file != null && mounted) {
        if (!file.existsSync()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Video dosyası bulunamadı.'), backgroundColor: Colors.redAccent),
          );
          return;
        }
        final model = VideoModel(
          path: file.path,
          title: item.title ?? 'Video',
          groupName: 'Galeri',
          sizeBytes: file.lengthSync(),
          duration: item.duration * 1000,
          progress: 0,
        );
        context.push('/video_player', extra: model);
      }
    } finally {
      if (mounted) setState(() => _isLoadingVideo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const Scaffold(backgroundColor: Colors.black);
    final currentItem = widget.items[_currentIndex];

    
    String dateStr = '';
    if (currentItem.createDateTime.year > 2000) {
      final d = currentItem.createDateTime;
      dateStr = '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: _showUI ? AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.6),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(true),
        ),
        title: Column(
          children: [
            Text(dateStr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
            Text('${_currentIndex + 1} / ${widget.items.length}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        centerTitle: true,
      ) : null,
      body: GestureDetector(
        onTap: _toggleUI,
        child: ExtendedImageGesturePageView.builder(
          controller: _pageController,
          itemCount: widget.items.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) {
            final item = widget.items[index];
            if (item.type == AssetType.image) {
              return ExtendedImage(
                image: AssetEntityImageProvider(item, isOriginal: true),
                fit: BoxFit.contain,
                mode: ExtendedImageMode.gesture,
                initGestureConfigHandler: (state) => GestureConfig(
                  minScale: 0.9,
                  animationMinScale: 0.7,
                  maxScale: 4.0,
                  animationMaxScale: 4.5,
                  speed: 1.0,
                  inertialSpeed: 100.0,
                  initialScale: 1.0,
                  inPageView: true,
                ),
              );
            } else {
              return Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  ExtendedImage(
                    image: AssetEntityImageProvider(item, isOriginal: false),
                    fit: BoxFit.contain,
                  ),
                  Container(color: Colors.black.withValues(alpha: 0.3)),
                  if (_isLoadingVideo && index == _currentIndex)
                    const CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                  else
                    IconButton(
                      iconSize: 80,
                      icon: const Icon(Icons.play_circle_fill_rounded, color: Colors.white),
                      onPressed: _isLoadingVideo ? null : () => _playVideo(item),
                    ),
                ],
              );
            }
          },
        ),
      ),
      bottomNavigationBar: _showUI ? Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        color: Colors.black.withValues(alpha: 0.6),
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: const Icon(Icons.ios_share_rounded, color: Colors.white), onPressed: _shareImage),
              if (currentItem.type == AssetType.image)
                IconButton(icon: const Icon(Icons.tune_rounded, color: Colors.white), onPressed: _editImage),
              IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.white), onPressed: _deleteImage),
            ],
          ),
        ),
      ) : null,
    );
  }
}

