import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get_thumbnail_video/index.dart';
import 'package:get_thumbnail_video/video_thumbnail.dart';
import 'package:image/image.dart' as img;
import '../../core/models/video_model.dart';


const _netflixRed = Color(0xFFE50914);

class GifCreatorScreen extends StatefulWidget {
  final VideoModel video;
  final int initialStartMs; 

  const GifCreatorScreen({
    super.key,
    required this.video,
    this.initialStartMs = 0,
  });

  @override
  State<GifCreatorScreen> createState() => _GifCreatorScreenState();
}

class _GifCreatorScreenState extends State<GifCreatorScreen> {
  bool _isConverting = false;
  String _status = '';
  String? _outputPath;
  double _progress = 0.0;

  
  late double _startSec;
  late double _endSec;
  late double _maxSec;
  double _fps = 10; 

  
  Uint8List? _startThumb;
  Uint8List? _endThumb;
  bool _loadingThumbs = false;

  @override
  void initState() {
    super.initState();
    final durationSec = (widget.video.duration / 1000).clamp(1.0, 600.0);
    _maxSec = durationSec;
    _startSec = (widget.initialStartMs / 1000).clamp(0.0, _maxSec - 3);
    _endSec = (_startSec + 3).clamp(_startSec + 1, _maxSec);
    _loadThumbnails();
  }

  Future<void> _loadThumbnails() async {
    setState(() => _loadingThumbs = true);
    try {
      final start = await VideoThumbnail.thumbnailData(
        video: widget.video.path,
        imageFormat: ImageFormat.JPEG,
        timeMs: (_startSec * 1000).toInt(),
        maxHeight: 140,
        quality: 60,
      );
      final end = await VideoThumbnail.thumbnailData(
        video: widget.video.path,
        imageFormat: ImageFormat.JPEG,
        timeMs: (_endSec * 1000).toInt(),
        maxHeight: 140,
        quality: 60,
      );
      if (mounted) setState(() { _startThumb = start.isEmpty ? null : start; _endThumb = end.isEmpty ? null : end; });
    } catch (_) {}
    if (mounted) setState(() => _loadingThumbs = false);
  }

  Future<void> _startConversion() async {
    final gapMs = ((_endSec - _startSec) * 1000).toInt();
    final intervalMs = (1000 / _fps).round();
    final frameCount = (gapMs / intervalMs).ceil().clamp(2, 60);

    setState(() {
      _isConverting = true;
      _status = 'Kareler çıkartılıyor (0/$frameCount)...';
      _progress = 0;
      _outputPath = null;
    });

    try {
      final outputDir = Directory('/storage/emulated/0/Weebplay/GIFs');
      if (!await outputDir.exists()) await outputDir.create(recursive: true);

      final fn = widget.video.title.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final outPath = '${outputDir.path}/${fn}_${DateTime.now().millisecondsSinceEpoch}.gif';

      img.Image? animation;
      for (int i = 0; i < frameCount; i++) {
        final timeMs = (_startSec * 1000 + i * intervalMs).toInt();
        final bytes = await VideoThumbnail.thumbnailData(
          video: widget.video.path,
          imageFormat: ImageFormat.JPEG,
          timeMs: timeMs,
          maxHeight: 270,
          quality: 50,
        );

        if (bytes.isNotEmpty) {
          final decoded = img.decodeImage(bytes);
          if (decoded != null) {
            
            final frame = img.Image.from(decoded);
            frame.frameDuration = intervalMs;
            if (animation == null) {
              animation = frame;
            } else {
              animation.addFrame(frame);
            }
          }
        }

        if (mounted) setState(() {
          _progress = (i + 1) / frameCount;
          _status = 'Kareler çıkartılıyor (${i + 1}/$frameCount)...';
        });
      }

      if (mounted) setState(() => _status = 'GIF kodlanıyor...');

      if (animation != null) {
        final gifBytes = img.encodeGif(animation, repeat: 0);
        await File(outPath).writeAsBytes(gifBytes);
        if (mounted) setState(() {
          _outputPath = outPath;
          _status = '✓ GIF oluşturuldu!\n$outPath';
        });
      } else {
        if (mounted) setState(() => _status = '✗ Hiçbir kare çıkartılamadı. Format desteklenmiyor olabilir.');
      }
    } catch (e) {
      if (mounted) setState(() => _status = '✗ Hata: $e');
    }

    if (mounted) setState(() { _isConverting = false; _progress = 1.0; });
  }

  String _fmtSec(double sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toInt().toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final gapSec = _endSec - _startSec;
    final estimatedFrames = (gapSec * _fps).ceil().clamp(2, 60);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 3, height: 20, color: _netflixRed, margin: const EdgeInsets.only(right: 10)),
            const Text('GIF Oluşturucu', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            
            Text(widget.video.title, style: const TextStyle(color: Colors.white70, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 24),

            
            Row(
              children: [
                Expanded(child: _buildThumbCard('Başlangıç', _startThumb, _fmtSec(_startSec))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(children: [
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white54, size: 22),
                    Text('${gapSec.toStringAsFixed(1)}s', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ]),
                ),
                Expanded(child: _buildThumbCard('Bitiş', _endThumb, _fmtSec(_endSec))),
              ],
            ),
            const SizedBox(height: 28),

            
            _sectionLabel('Başlangıç Noktası', _fmtSec(_startSec)),
            _styledSlider(
              value: _startSec,
              min: 0,
              max: _maxSec - 1,
              color: Colors.greenAccent,
              onChanged: (v) {
                setState(() {
                  _startSec = v;
                  if (_endSec <= _startSec + 0.5) _endSec = (_startSec + 1).clamp(0, _maxSec);
                });
                _loadThumbnails();
              },
            ),
            const SizedBox(height: 16),

            
            _sectionLabel('Bitiş Noktası', _fmtSec(_endSec)),
            _styledSlider(
              value: _endSec,
              min: 0.5,
              max: _maxSec,
              color: _netflixRed,
              onChanged: (v) {
                setState(() {
                  _endSec = v;
                  if (_startSec >= _endSec - 0.5) _startSec = (_endSec - 1).clamp(0, _maxSec);
                });
                _loadThumbnails();
              },
            ),
            const SizedBox(height: 20),

            
            _sectionLabel('Kare Hızı (FPS)', '${_fps.toInt()} fps'),
            _styledSlider(
              value: _fps,
              min: 5,
              max: 24,
              divisions: 19,
              color: Colors.amberAccent,
              onChanged: (v) => setState(() => _fps = v.roundToDouble()),
            ),
            const SizedBox(height: 28),

            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.white54, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${gapSec.toStringAsFixed(1)} saniyelik GIF  •  $estimatedFrames kare  •  ${_fps.toInt()} fps',
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 2),
                    const Text('Büyük GIF\'ler işlenirken biraz zaman alabilir.', style: TextStyle(color: Colors.white38, fontSize: 11)),
                  ])),
                ],
              ),
            ),
            const SizedBox(height: 28),

            
            if (_isConverting) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: Colors.white12,
                  color: _netflixRed,
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 12),
              Text(_status, style: const TextStyle(color: Colors.white54, fontSize: 12), textAlign: TextAlign.center),
              const SizedBox(height: 20),
            ],

            
            if (!_isConverting && _status.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: _outputPath != null ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _outputPath != null ? Colors.greenAccent.withValues(alpha: 0.4) : Colors.redAccent.withValues(alpha: 0.4)),
                ),
                child: Text(_status,
                    style: TextStyle(color: _outputPath != null ? Colors.greenAccent : Colors.redAccent, fontSize: 12),
                    textAlign: TextAlign.center),
              ),

            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isConverting ? Colors.white12 : _netflixRed,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                onPressed: _isConverting ? null : _startConversion,
                icon: _isConverting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  _isConverting ? 'Oluşturuluyor...' : 'GIF Oluştur  (${gapSec.toStringAsFixed(1)}s)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbCard(String label, Uint8List? thumb, String time) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 90,
            color: Colors.white10,
            child: _loadingThumbs
                ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38)))
                : (thumb != null
                    ? Image.memory(thumb, fit: BoxFit.cover, width: double.infinity)
                    : const Icon(Icons.image_not_supported_rounded, color: Colors.white24, size: 32)),
          ),
        ),
        const SizedBox(height: 4),
        Text(time, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _sectionLabel(String title, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20)),
        child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    ]),
  );

  Widget _styledSlider({required double value, required double min, required double max, required Color color, int? divisions, required ValueChanged<double> onChanged}) {
    return SliderTheme(
      data: SliderThemeData(
        activeTrackColor: color,
        inactiveTrackColor: Colors.white12,
        thumbColor: color,
        overlayColor: color.withValues(alpha: 0.2),
        trackHeight: 3,
      ),
      child: Slider(value: value, min: min, max: max, divisions: divisions, onChanged: onChanged),
    );
  }
}

