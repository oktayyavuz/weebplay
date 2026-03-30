---
name: flutter-media-mastery
description: "Master level skills for building highly performant, native-grade Media Player, Video streaming, and File Navigation apps using Flutter, emphasizing async I/O optimization, PiP mode, progress persistence, and storage permissions."
---

# Flutter Native Media Player & Storage Mastery

Bu skill, yoğun dosya I/O işlemlerini, galeri geçişlerini, thumbnail üretimini, Android 11+ depolama semantiğini ve video oynatıcı yaşam döngüsü yönetimini kapsar. WeebPlayer projesi üzerinde edinilmiş gerçek deneyimlerle örneklendirilmiştir.

---

## 1. Thumbnail Platform Kanalı Kilitleme Sorunu

**Problem Kalıbı:** `GridView.builder` içinde her hücre için `VideoThumbnail.thumbnailData()` çağırmak, Android/iOS native method channel'larını kilitler. 50+ video içeren listede UI tamamen donar.

**Örnek Hatalı Kod:**
```dart
// YANLIŞ: Her hücre build edildiğinde yeni bir platform channel isteği
FutureBuilder(
  future: VideoThumbnail.thumbnailData(video: path), // Kilitlenir!
  builder: ...
)
```

**Çözüm — Null-Sentinel Kuyruk Sistemi:**
```dart
class ThumbnailService {
  static final Map<String, Uint8List?> _memoryCache = {};
  static final List<_ThumbnailTask> _queue = [];
  static int _activeOps = 0;
  static const int _maxConcurrent = 2; // Platform channel nefes alır

  static Future<Uint8List?> getThumbnail(String path) async {
    // 1. Null sentinel dahil memory cache kontrol (null = "denendi, başarısız")
    if (_memoryCache.containsKey(path)) return _memoryCache[path];

    // 2. Disk cache kontrol
    final cacheFile = File('$_cacheDirPath/${path.hashCode}.jpg');
    if (cacheFile.existsSync()) {
      final bytes = cacheFile.readAsBytesSync();
      _memoryCache[path] = bytes.isEmpty ? null : bytes;
      return _memoryCache[path];
    }

    // 3. Kuyruğa ekle, await et
    final completer = Completer<Uint8List?>();
    _queue.add(_ThumbnailTask(videoPath: path, completer: completer));
    _processQueue();
    final result = await completer.future;

    // ÖNEMLİ: null olsa bile cache'e yaz → tekrar kuyruğa girmez
    _memoryCache[path] = result;
    if (result != null) cacheFile.writeAsBytes(result).catchError((_) => cacheFile);
    return result;
  }
}
```

**Kritik Nokta:** `null` sonuçları cache'e yazmak, aynı kırık video için sonsuza kadar yeniden deneme döngüsünü engeller.

---

## 2. Tarayıcı Dar Boğazı — Streaming Yield Deseni

**Problem Kalıbı:** `Directory.list(recursive: true)` ile tüm dosyaları topladıktan sonra UI'ı güncellemek → 2-3 dakika beyaz ekran.

**Çözüm — Zamansal Yield + Kara Liste:**
```dart
static Stream<List<VideoModel>> streamDeviceVideos() async* {
  // Önce cache'i an be an bas (anında UI)
  final cached = DBService.getLibraryCache();
  if (cached != null) yield cached.map(...).toList();

  // Kara liste: Bu klasörlere girme
  static const Set<String> _blocklist = {
    'android', 'music', 'podcasts', 'whatsapp images',
    'whatsapp audio', 'cache', 'tmp', '.thumbnails', 'node_modules',
  };

  DateTime lastYield = DateTime.now();
  List<VideoModel> batch = [];

  await for (final video in _scanFolderForVideos(rootDir)) {
    batch.add(video);
    final elapsed = DateTime.now().difference(lastYield).inSeconds;
    
    // 2 saniyede bir VEYA 20 videoda bir ara güncelleme
    if (elapsed >= 2 || batch.length % 20 == 0) {
      yield List.from(batch); // Kopya yield et
      lastYield = DateTime.now();
    }
  }
  yield batch; // Final
  DBService.saveLibraryCache(batch.map((v) => v.toJson()).toList());
}
```

---

## 3. Video Player Sonsuz Loading Sorunu (Forever Loading)

**Problem Kalıbı:** `_controller.initialize()` başarısız olduğunda exception yakalanmaz → ekran forever loading.

**Çözüm — try-catch + Timeout + Dosya Kontrolü:**
```dart
Future<void> _initPlayer() async {
  // 1. Dosya varlık kontrolü (en yaygın sorun)
  if (!File(widget.video.path).existsSync()) {
    setState(() { _hasError = true; _errorMessage = 'Dosya bulunamadı'; });
    return;
  }

  try {
    _controller = VideoPlayerController.file(File(widget.video.path));
    
    // 2. Timeout — cihaz askıda kalmasın
    await _controller.initialize().timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw TimeoutException('Format desteklenmiyor'),
    );

    // 3. Taze progress DB'den oku (stale model bypass)
    final fresh = DBService.getProgress(widget.video.path);
    final progress = fresh?['progress'] as int? ?? 0;
    if (progress > 0) {
      await _controller.seekTo(Duration(milliseconds: progress));
    }

    _controller.play();
    setState(() => _isInit = true);
  } catch (e) {
    setState(() { _hasError = true; _errorMessage = e.toString(); });
  }
}
```

**Kritik Nokta:** `widget.video.progress` stale olabilir — her zaman `DBService.getProgress()` ile taze oku.

---

## 4. PiP (Picture-in-Picture) Modu

**Bağımlılıklar:**
```yaml
dependencies:
  simple_pip_mode: ^1.1.0   # 160/160 pub points, stabil
```

**AndroidManifest.xml:**
```xml
<activity
  android:name=".MainActivity"
  android:supportsPictureInPicture="true"
  android:configChanges="orientation|keyboardHidden|screenSize|smallestScreenSize">
```

**Player Entegrasyonu:**
```dart
class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Lifecycle hook
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      // Uygulamadan çıkılırken otomatik PiP
      SimplePip().enterPipMode(seamlessResize: true);
    }
  }

  // Manuel PiP butonu
  void _togglePiP() async {
    if (await SimplePip.isPipAvailable) {
      SimplePip().enterPipMode(seamlessResize: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PipWidget(
      onPipEntered: () => setState(() => _isPiP = true),
      onPipExited: () => setState(() => _isPiP = false),
      // PiP modunda sadece video göster, kontroller gizle
      child: Scaffold(
        body: Stack(children: [
          VideoPlayer(_controller),
          if (!_isPiP) ..._buildControls(), // Kontroller PiP'te gizli
        ]),
      ),
    );
  }
}
```

---

## 5. Bölüm Navigasyonu (önceki/sonraki)

**Mantık:** Aynı `groupName`'e sahip videoları sıralayıp `pushReplacement` ile geç.

```dart
void _loadSiblingEpisodes() {
  ref.read(libraryProvider).whenData((videos) {
    final siblings = videos
        .where((v) => v.groupName == widget.video.groupName)
        .toList()
      ..sort((a, b) => (a.episode ?? 0).compareTo(b.episode ?? 0));
    setState(() {
      _siblingVideos = siblings;
      _currentEpIndex = siblings.indexWhere((v) => v.path == widget.video.path);
    });
  });
}

void _playEpisode(VideoModel video) {
  // Mevcut progress'i kaydet
  DBService.saveProgress(widget.video.path, _currentPos.inMilliseconds, ...);
  context.pushReplacement('/video_player', extra: video); // NOT: push değil pushReplacement
}
```

---

## 6. Android Scoped Storage (11+)

**Problem:** `File.deleteSync()` / `File.renameSync()` → `Permission denied` (storage izni olsa bile).

**Çözüm:**
```dart
// pubspec.yaml: permission_handler: ^12.0.1
Future<bool> _checkManagePermission(BuildContext ctx) async {
  final status = await Permission.manageExternalStorage.status;
  if (!status.isGranted) {
    final result = await Permission.manageExternalStorage.request();
    if (!result.isGranted && ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('Tüm Dosyalara Erişim izni gerekli!'))
      );
    }
    return result.isGranted;
  }
  return true;
}

// Kullanım:
final hasPerm = await _checkManagePermission(context);
if (!hasPerm) return;
try {
  File(video.path).deleteSync();
} catch (e) {
  // ASLA catch(_){} yazma — kullanıcıya bildir!
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Silinemedi: $e'), backgroundColor: Colors.redAccent)
  );
}
```

---

## 7. Galeri Albüm Gruplandırma (photo_manager)

**Problem:** `AssetPathEntity.name` bazen tarih döndürür (Camera Roll), bazen boş string.

**Çözüm — relativePath ile gruplandır:**
```dart
// gallery_screen.dart
Map<String, List<AssetEntity>> _buildAlbums(List<AssetEntity> items) {
  final Map<String, List<AssetEntity>> albums = {};
  for (final item in items) {
    // "Camera/", "Screenshots/" gibi path'ten klasör adını çıkar
    final parts = (item.relativePath ?? '').split('/');
    final folderName = parts.length > 1 ? parts[parts.length - 2] : 'Diğer';
    albums.putIfAbsent(folderName, () => []).add(item);
  }
  return albums;
}
```

---

## 8. Yaygın Hatalar ve Kontrol Listesi

| Hata | Sebep | Çözüm |
|------|-------|-------|
| Forever loading | `initialize()` exception yutuldu | `try-catch + timeout` |
| Video yanlış yerden başlıyor | `widget.video.progress` stale | `DBService.getProgress()` ile taze oku |
| Platform channel kilitleniyor | Eş zamanlı 50+ thumbnail isteği | Kuyruk limiter, `_maxConcurrent = 2` |
| `GoException: no routes for /player` | String path push, `VideoModel` bekliyor | `context.push('/video_player', extra: VideoModel(...))` |
| Rename/Delete sessizce başarısız | `catch (_) {}` | Her zaman kullanıcıya SnackBar bildir |
| Albüm adları tarih gösteriyor | `AssetPathEntity.name` kullanımı | `item.relativePath` ile manuel grupla |
