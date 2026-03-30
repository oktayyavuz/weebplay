# 🎬 WeebPlayer

![WeebPlayer Banner](file:///C:/Users/Pc/.gemini/antigravity/brain/dd2a8089-bbea-4a9f-b51b-b410e7807055/weebplayer_banner_1774873110847.png)

**WeebPlayer** is a modern, high-performance, and feature-rich media player application built with Flutter. Designed for anime fans and media enthusiasts, it offers a seamless experience for both video playback and image editing.

[TR] [Türkçe dökümantasyon için buraya tıklayın.](file:///c:/Users/Pc/OneDrive/Desktop/weebplay/README_TR.md)

---

## ✨ Key Features

### 📺 Advanced Video Playback
- **PiP (Picture-in-Picture) Support**: Continue watching your favorite content while multitasking.
- **Smart Resume**: Automatically saves your progress and resumes from where you left off.
- **Gesture Controls**: Intuitive brightness and volume control via swipe gestures.
- **Sibling Navigation**: Easily skip to the previous or next episode in the same folder.
- **Error Protection**: Robust handling for file errors and loading timeouts.

### 🎨 Integrated Photo Editor
- **Professional Tools**: Filter, crop, rotate, and annotate your images.
- **High Quality**: Powered by `pro_image_editor` for native-grade editing.

### 📁 Smart Media Management
- **Thumbnail Queue System**: Efficient background thumbnail generation with disk and memory caching.
- **Deep Scanning**: Automatic device scanning with custom blacklist filters (WhatsApp, cache, etc.).
- **Album Grouping**: Group media by folders for organized navigation.

---

## 🛠️ Tech Stack

- **Framework**: [Flutter](https://flutter.dev)
- **State Management**: [Riverpod](https://riverpod.dev)
- **Database**: [Hive](https://docs.hivedb.dev) (NoSQL)
- **Navigation**: [GoRouter](https://pub.dev/packages/go_router)
- **Engines**: 
  - Video: `video_player` + `chewie`
  - Image: `extended_image` + `pro_image_editor`
  - Animations: `flutter_animate`

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (Channel stable)
- Android Studio / VS Code with Flutter extension
- An Android device or emulator

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/oktayyavuz/weebplay.git
   ```
2. Navigate to the project directory:
   ```bash
   cd weebplay
   ```
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app:
   ```bash
   flutter run
   ```

---

## 📸 Screenshots

| Home | Folders | Player |
| :---: | :---: | :---: |
| ![Home Screen](./screenshots/home.png) | ![Folders View](./screenshots/folders.png) | ![Video Player](./screenshots/player.png) |

| Gallery | Anime Archive | Tab View |
| :---: | :---: | :---: |
| ![Gallery Folder](./screenshots/gallery-folder.png) | ![Anime Folder](./screenshots/anime-folder.png) | ![Anime Tab](./screenshots/anime-tab.png) |

---

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---
*Created with ❤️ by the WeebPlayer Team.*
