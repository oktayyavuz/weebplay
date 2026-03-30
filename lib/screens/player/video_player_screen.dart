import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:perfect_volume_control/perfect_volume_control.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:simple_pip_mode/simple_pip.dart';
import 'package:simple_pip_mode/pip_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/video_model.dart';
import '../../core/services/db_service.dart';
import '../../features/library/providers/library_provider.dart';


const _netflixRed = Color(0xFFE50914);

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final VideoModel video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen>
    with WidgetsBindingObserver {
  
  late VideoPlayerController _controller;
  bool _isInit = false;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isPlaying = true;
  Duration _currentPos = Duration.zero;
  StreamSubscription<double>? _volumeSub;

  
  bool _showUI = true;
  Timer? _hideTimer;
  bool _isLocked = false;
  bool _isPiP = false;
  bool _isEpisodeChange = false;
  bool _isLandscape = true; 

  
  int _seekAccumulatorLeft = 0;   
  int _seekAccumulatorRight = 0;  
  bool _showLeftSeek = false;
  bool _showRightSeek = false;
  Timer? _seekCommitTimerLeft;
  Timer? _seekCommitTimerRight;

  
  double _volume = 0.5;
  double _brightness = 0.5;
  bool _showVolumeIndicator = false;
  bool _showBrightnessIndicator = false;

  
  List<VideoModel> _siblingVideos = [];
  int _currentEpIndex = -1;

  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    _initSystemUI();
    _initPlayer();
    _loadSiblingEpisodes();
  }

  Future<void> _initSystemUI() async {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    
    SystemChrome.setPreferredOrientations([]);
    try {
      _brightness = await ScreenBrightness().application;
      PerfectVolumeControl.hideUI = true;
      _volumeSub = PerfectVolumeControl.stream.listen((vol) {
        if (mounted) setState(() => _volume = vol);
      });
      _volume = await PerfectVolumeControl.getVolume();
    } catch (_) {}
  }

  Future<void> _initPlayer() async {
    final videoFile = File(widget.video.path);
    if (!videoFile.existsSync()) {
      if (mounted) setState(() { _hasError = true; _errorMessage = 'Video dosyası bulunamadı:\n${widget.video.path}'; });
      return;
    }

    try {
      _controller = VideoPlayerController.file(videoFile);
      await _controller.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Video yüklenemedi. Format desteklenmiyor veya dosya bozuk.'),
      );

      
      final fresh = DBService.getProgress(widget.video.path);
      final progress = fresh?['progress'] as int? ?? widget.video.progress;
      if (progress > 0) {
        await _controller.seekTo(Duration(milliseconds: progress));
      }

      _controller.addListener(() {
        if (!mounted) return;
        setState(() {
          _currentPos = _controller.value.position;
          _isPlaying = _controller.value.isPlaying;
        });
        
        if (_currentPos.inMilliseconds > 0 && _currentPos.inMilliseconds % 5000 < 300) {
          DBService.saveProgress(widget.video.path, _currentPos.inMilliseconds, _controller.value.duration.inMilliseconds);
        }
      });

      _controller.play();
      if (mounted) setState(() => _isInit = true);

      
      final aspect = _controller.value.aspectRatio;
      _isLandscape = aspect >= 1.0;
      _applyOrientation();

      _startHideTimer();
    } catch (e) {
      if (mounted) setState(() { _hasError = true; _errorMessage = e.toString().replaceAll('Exception: ', ''); });
    }
  }

  void _loadSiblingEpisodes() {
    ref.read(libraryProvider).whenData((videos) {
      final siblings = videos
          .where((v) => v.groupName == widget.video.groupName)
          .toList()
        ..sort((a, b) => (a.episode ?? 0).compareTo(b.episode ?? 0));
      if (mounted) {
        setState(() {
          _siblingVideos = siblings;
          _currentEpIndex = siblings.indexWhere((v) => v.path == widget.video.path);
        });
      }
    });
  }

  

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    
    if (state == AppLifecycleState.paused) {
      SimplePip().enterPipMode(seamlessResize: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _seekCommitTimerLeft?.cancel();
    _seekCommitTimerRight?.cancel();
    if (_isInit) {
      DBService.saveProgress(widget.video.path, _currentPos.inMilliseconds, _controller.value.duration.inMilliseconds);
      _controller.pause();
      _controller.dispose();
    }
    WakelockPlus.disable();
    _volumeSub?.cancel();
    
    if (!_isEpisodeChange) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  

  void _applyOrientation() {
    if (_isLandscape) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _toggleRotation() {
    setState(() => _isLandscape = !_isLandscape);
    _applyOrientation();
  }

  void _togglePiP() async {
    if (await SimplePip.isPipAvailable) {
      SimplePip().enterPipMode(seamlessResize: true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu cihaz PiP modunu desteklemiyor.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  void _playEpisode(VideoModel video) {
    if (_isInit) {
      _controller.pause();
      DBService.saveProgress(widget.video.path, _currentPos.inMilliseconds, _controller.value.duration.inMilliseconds);
    }
    _isEpisodeChange = true; 
    context.pushReplacement('/video_player', extra: video);
  }

  void _playPrevious() { if (_currentEpIndex > 0) _playEpisode(_siblingVideos[_currentEpIndex - 1]); }
  void _playNext() { if (_currentEpIndex >= 0 && _currentEpIndex < _siblingVideos.length - 1) _playEpisode(_siblingVideos[_currentEpIndex + 1]); }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showUI = false);
    });
  }

  void _toggleUI() {
    if (_isLocked) {
      
      setState(() => _showUI = true);
      _startHideTimer();
      return;
    }
    setState(() => _showUI = !_showUI);
    if (_showUI) _startHideTimer();
  }

  

  void _addSeekLeft(int seconds) {
    if (!_isInit) return;
    setState(() {
      _seekAccumulatorLeft += seconds;
      _showLeftSeek = true;
    });
    _seekCommitTimerLeft?.cancel();
    _seekCommitTimerLeft = Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final ms = _seekAccumulatorLeft * 1000;
      final newPos = _currentPos + Duration(milliseconds: ms);
      final clamped = newPos.inMilliseconds.clamp(0, _controller.value.duration.inMilliseconds);
      _controller.seekTo(Duration(milliseconds: clamped));
      setState(() { _seekAccumulatorLeft = 0; _showLeftSeek = false; });
      _startHideTimer();
    });
  }

  void _addSeekRight(int seconds) {
    if (!_isInit) return;
    setState(() {
      _seekAccumulatorRight += seconds;
      _showRightSeek = true;
    });
    _seekCommitTimerRight?.cancel();
    _seekCommitTimerRight = Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      final ms = _seekAccumulatorRight * 1000;
      final newPos = _currentPos + Duration(milliseconds: ms);
      final clamped = newPos.inMilliseconds.clamp(0, _controller.value.duration.inMilliseconds);
      _controller.seekTo(Duration(milliseconds: clamped));
      setState(() { _seekAccumulatorRight = 0; _showRightSeek = false; });
      _startHideTimer();
    });
  }

  
  void _buttonSeekBack() => _addSeekLeft(-10);
  void _buttonSeekForward() => _addSeekRight(10);

  String _formatDuration(Duration d) {
    String dd(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:${dd(d.inMinutes.remainder(60))}:${dd(d.inSeconds.remainder(60))}' : '${dd(d.inMinutes)}:${dd(d.inSeconds.remainder(60))}';
  }

  

  @override
  Widget build(BuildContext context) {
    if (_hasError) return _buildErrorScreen();
    if (!_isInit) return _buildLoadingScreen();

    final maxMs = _controller.value.duration.inMilliseconds.toDouble();
    final safeMax = maxMs > 0 ? maxMs : 100.0;
    final safeVal = _currentPos.inMilliseconds.toDouble().clamp(0.0, safeMax);
    final hasPrev = _currentEpIndex > 0;
    final hasNext = _currentEpIndex >= 0 && _currentEpIndex < _siblingVideos.length - 1;

    return PipWidget(
      onPipEntered: () => setState(() => _isPiP = true),
      onPipExited: () => setState(() => _isPiP = false),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleUI,
          onDoubleTapDown: _isLocked ? null : (details) {
            final w = MediaQuery.of(context).size.width;
            if (details.globalPosition.dx < w / 2) {
              _addSeekLeft(-10);
            } else {
              _addSeekRight(10);
            }
          },
          
          onVerticalDragUpdate: _isLocked ? null : (details) {
            final w = MediaQuery.of(context).size.width;
            final delta = details.primaryDelta! / -300;
            if (details.globalPosition.dx < w / 2) {
              setState(() { _brightness = (_brightness + delta).clamp(0.0, 1.0); _showBrightnessIndicator = true; _showVolumeIndicator = false; });
              ScreenBrightness().setApplicationScreenBrightness(_brightness);
            } else {
              setState(() { _volume = (_volume + delta).clamp(0.0, 1.0); _showVolumeIndicator = true; _showBrightnessIndicator = false; });
              PerfectVolumeControl.setVolume(_volume);
            }
          },
          onVerticalDragEnd: _isLocked ? null : (_) {
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) setState(() { _showBrightnessIndicator = false; _showVolumeIndicator = false; });
            });
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              
              Center(
                child: AspectRatio(
                  aspectRatio: _controller.value.aspectRatio,
                  child: VideoPlayer(_controller),
                ),
              ),

              
              if (_showLeftSeek)
                Positioned(
                  left: 0, top: 0, bottom: 0,
                  child: _buildSeekOverlay(true, _seekAccumulatorLeft),
                ),

              
              if (_showRightSeek)
                Positioned(
                  right: 0, top: 0, bottom: 0,
                  child: _buildSeekOverlay(false, _seekAccumulatorRight),
                ),

              
              if (_showBrightnessIndicator)
                Positioned(left: 40, top: 0, bottom: 0, child: Center(child: _buildSideIndicator(Icons.light_mode_rounded, _brightness))),
              if (_showVolumeIndicator)
                Positioned(right: 40, top: 0, bottom: 0, child: Center(child: _buildSideIndicator(Icons.volume_up_rounded, _volume))),

              
              if (_isLocked && _showUI)
                Positioned(
                  top: 20, right: 20,
                  child: SafeArea(
                    child: GestureDetector(
                      onTap: () => setState(() { _isLocked = false; _showUI = true; _startHideTimer(); }),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(30), border: Border.all(color: _netflixRed, width: 1.5)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: const [
                          Icon(Icons.lock_rounded, color: _netflixRed, size: 20),
                          SizedBox(width: 8),
                          Text('Kilit Açmak için Dokun', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
                ),

              
              if (!_isPiP && !_isLocked)
                AnimatedOpacity(
                  opacity: _showUI ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: IgnorePointer(
                    ignoring: !_showUI,
                    child: Stack(
                      fit: StackFit.loose,
                      children: [
                        
                        Positioned(
                          top: 0, left: 0, right: 0,
                          child: Container(
                            height: 100,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.black.withValues(alpha: 0.85), Colors.transparent],
                              ),
                            ),
                          ),
                        ),

                        
                        Positioned(
                          top: 0, left: 0, right: 0,
                          child: SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                                    onPressed: () => context.pop(),
                                  ),
                                  
                                  Container(width: 3, height: 22, color: _netflixRed, margin: const EdgeInsets.only(right: 10)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          widget.video.title,
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 0.2),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (_siblingVideos.length > 1)
                                          Text('${_currentEpIndex + 1}/${_siblingVideos.length} Bölüm', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  
                                  _topBtn(Icons.picture_in_picture_rounded, _togglePiP),
                                  
                                  _topBtn(Icons.gif_box_rounded, () {
                                    _controller.pause();
                                    context.push('/gif_creator', extra: {
                                      'video': widget.video,
                                      'startMs': _currentPos.inMilliseconds,
                                    });
                                  }),
                                  
                                  _topBtn(
                                    _isLandscape ? Icons.screen_lock_rotation_rounded : Icons.stay_current_landscape_rounded,
                                    _toggleRotation,
                                  ),
                                  
                                  _topBtn(Icons.lock_outline_rounded, () {
                                    setState(() { _isLocked = true; _showUI = false; });
                                  }),
                                ],
                              ),
                            ),
                          ),
                        ),

                        
                        Positioned.fill(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  
                                  _epBtn(Icons.skip_previous_rounded, hasPrev ? _playPrevious : null),
                                  const SizedBox(width: 4),
                                  
                                  _seekBtn(Icons.replay_10_rounded, _buttonSeekBack),
                                  const SizedBox(width: 16),
                                  
                                  GestureDetector(
                                    onTap: () {
                                      _isPlaying ? _controller.pause() : _controller.play();
                                      _startHideTimer();
                                    },
                                    child: Container(
                                      width: 76,
                                      height: 76,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _netflixRed.withValues(alpha: 0.15),
                                        border: Border.all(color: _netflixRed, width: 2.5),
                                      ),
                                      child: Icon(
                                        _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 44,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  
                                  _seekBtn(Icons.forward_10_rounded, _buttonSeekForward),
                                  const SizedBox(width: 4),
                                  
                                  _epBtn(Icons.skip_next_rounded, hasNext ? _playNext : null),
                                ],
                              ),
                            ],
                          ),
                        ),

                        
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Container(
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Colors.black.withValues(alpha: 0.9), Colors.transparent],
                              ),
                            ),
                          ),
                        ),

                        
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  
                                  SliderTheme(
                                    data: SliderThemeData(
                                      activeTrackColor: _netflixRed,
                                      inactiveTrackColor: Colors.white24,
                                      thumbColor: Colors.white,
                                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                                      overlayColor: _netflixRed.withValues(alpha: 0.25),
                                      trackHeight: 3.0,
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: Slider(
                                      value: safeVal,
                                      max: safeMax,
                                      onChanged: (val) {
                                        _controller.seekTo(Duration(milliseconds: val.toInt()));
                                        _startHideTimer();
                                      },
                                    ),
                                  ),
                                  
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(_formatDuration(_currentPos), style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                                        Text(_formatDuration(_controller.value.duration), style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  

  Widget _buildSeekOverlay(bool isLeft, int accumulated) {
    final label = isLeft
        ? (accumulated <= -10 ? '${accumulated}s' : '-10s')
        : (accumulated >= 10 ? '+${accumulated}s' : '+10s');
    final icon = isLeft ? Icons.fast_rewind_rounded : Icons.fast_forward_rounded;
    return Container(
      width: MediaQuery.of(context).size.width / 2.5,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: isLeft ? Alignment.centerLeft : Alignment.centerRight,
          radius: 1.0,
          colors: [_netflixRed.withValues(alpha: 0.35), Colors.transparent],
        ),
      ),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: Colors.white),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: _netflixRed.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(20)),
            child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ]),
      ),
    );
  }

  Widget _buildSideIndicator(IconData icon, double value) {
    final color = icon == Icons.volume_up_rounded ? Colors.white : Colors.amberAccent;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(20)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          width: 7,
          child: RotatedBox(
            quarterTurns: 3,
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: Colors.white24,
              color: color,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text('${(value * 100).toInt()}%', style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ]),
    );
  }

  Widget _buildErrorScreen() => Scaffold(
    backgroundColor: Colors.black,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 72),
          const SizedBox(height: 20),
          const Text('Video Oynatılamadı', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(_errorMessage, style: const TextStyle(color: Colors.white54, fontSize: 13), textAlign: TextAlign.center),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => context.pop(),
            style: ElevatedButton.styleFrom(backgroundColor: _netflixRed),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            label: const Text('Geri Dön', style: TextStyle(color: Colors.white)),
          ),
        ]),
      ),
    ),
  );

  Widget _buildLoadingScreen() => Scaffold(
    backgroundColor: Colors.black,
    body: Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox(
          width: 48, height: 48,
          child: CircularProgressIndicator(color: _netflixRed, strokeWidth: 3),
        ),
        const SizedBox(height: 20),
        const Text('Video yükleniyor...', style: TextStyle(color: Colors.white54)),
        const SizedBox(height: 8),
        Text(widget.video.title, style: const TextStyle(color: Colors.white70, fontSize: 13), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );

  
  Widget _topBtn(IconData icon, VoidCallback onPressed) => IconButton(
    icon: Icon(icon, color: Colors.white, size: 22),
    padding: const EdgeInsets.all(8),
    onPressed: onPressed,
  );

  
  Widget _seekBtn(IconData icon, VoidCallback onPressed) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(50),
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(icon, color: Colors.white, size: 38),
      ),
    ),
  );

  
  Widget _epBtn(IconData icon, VoidCallback? onPressed) => IconButton(
    iconSize: 32,
    icon: Icon(icon, color: onPressed != null ? Colors.white : Colors.white24),
    onPressed: onPressed,
  );
}

