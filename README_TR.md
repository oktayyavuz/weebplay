# 🎬 WeebPlayer

![WeebPlayer Banner](file:///C:/Users/Pc/.gemini/antigravity/brain/dd2a8089-bbea-4a9f-b51b-b410e7807055/weebplayer_banner_1774873110847.png)

**WeebPlayer**, Flutter ile geliştirilmiş, anime hayranları ve medya meraklıları için tasarlanmış modern, yüksek performanslı ve zengin özelliklere sahip bir medya oynatıcı uygulamasıdır. Hem video oynatma hem de gelişmiş fotoğraf düzenleme deneyimini bir arada sunar.

[EN] [English documentation click here.](file:///c:/Users/Pc/OneDrive/Desktop/weebplay/README.md)

---

## ✨ Öne Çıkan Özellikler

### 📺 Gelişmiş Video Oynatıcı
- **PiP (Resim içinde Resim) Desteği**: Çoklu görev yaparken en sevdiğiniz içerikleri izlemeye devam edin.
- **Akıllı Devam Etme**: Kaldığınız yeri otomatik olarak kaydeder ve bir sonraki açılışta saniyeyi hatırlar.
- **Kaydırma Kontrolleri**: Parlaklık ve ses seviyesini sezgisel kaydırma hareketleriyle kontrol edin.
- **Bölüm Geçişi**: Aynı klasördeki önceki veya sonraki videoyu kolayca oynatın.
- **Hata Koruması**: Dosya hataları ve yükleme zaman aşımı için sağlam hata yönetimi.

### 🎨 Entegre Fotoğraf Düzenleyici
- **Profesyonel Araçlar**: Filtreleme, kırpma, döndürme ve notlar ekleme özellikleri.
- **Yüksek Kalite**: Yerel düzenleme standartlarında `pro_image_editor` ile güçlendirilmiştir.

### 📁 Akıllı Medya Yönetimi
- **Thumbnail Kuyruk Sistemi**: Disk ve bellek önbellekleme ile verimli arka plan küçük resim oluşturma.
- **Derin Tarama**: Özelleştirilebilir kara liste filtreleriyle (WhatsApp, önbellek vb.) kapsamlı cihaz taraması.
- **Albüm Gruplandırma**: Medyayı düzenli gezinme için klasörlere göre gruplandırır.

---

## 🛠️ Teknoloji Yığını

- **Çatı**: [Flutter](https://flutter.dev)
- **Durum Yönetimi**: [Riverpod](https://riverpod.dev)
- **Veritabanı**: [Hive](https://docs.hivedb.dev) (NoSQL)
- **Yönlendirme**: [GoRouter](https://pub.dev/packages/go_router)
- **Motorlar**: 
  - Video: `video_player` + `chewie`
  - Görsel: `extended_image` + `pro_image_editor`
  - Animasyonlar: `flutter_animate`

---

## 🚀 Başlarken

### Gereksinimler
- Flutter SDK (Channel stable)
- Android Studio / VS Code (Flutter eklentisi ile)
- Bir Android cihaz veya emülatör

### Kurulum

1. Depoyu klonlayın:
   ```bash
   git clone https://github.com/oktayyavuz/weebplay.git
   ```
2. Proje dizinine gidin:
   ```bash
   cd weebplay
   ```
3. Bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
4. Uygulamayı çalıştırın:
   ```bash
   flutter run
   ```

---

## 📸 Ekran Görüntüleri

| Ana Ekran | Klasörler | Video Oynatıcı |
| :---: | :---: | :---: |
| ![Ana Ekran](./screenshots/home.png) | ![Klasör Görünümü](./screenshots/folders.png) | ![Video Oynatıcı](./screenshots/player.png) |

| Galeri | Anime Arşivi | Tab Görünümü |
| :---: | :---: | :---: |
| ![Galeri Klasörü](./screenshots/gallery-folder.png) | ![Anime Klasörü](./screenshots/anime-folder.png) | ![Anime Tab](./screenshots/anime-tab.png) |

---

## 📜 Lisans

Bu proje MIT Lisansı ile lisanslanmıştır - detaylar için [LICENSE](LICENSE) dosyasına göz atın.

---
*WeebPlayer Ekibi tarafından ❤️ ile oluşturulmuştur.*
