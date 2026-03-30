import 'package:go_router/go_router.dart';
import '../screens/home/home_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/main/main_screen.dart';
import '../screens/folders/folders_screen.dart';
import '../screens/folders/physical_folder_screen.dart';
import '../screens/gallery/gallery_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/folders/folder_detail_screen.dart';
import '../../core/models/video_model.dart';
import '../screens/player/video_player_screen.dart';
import '../screens/player/gif_creator_screen.dart';
import 'package:photo_manager/photo_manager.dart';
import '../screens/gallery/gallery_viewer_screen.dart';
import '../screens/gallery/album_detail_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/folder_detail/:groupName',
      builder: (context, state) => FolderDetailScreen(
        groupName: state.pathParameters['groupName']!,
      ),
    ),
    GoRoute(
      path: '/video_player',
      builder: (context, state) {
        return VideoPlayerScreen(
          video: state.extra as VideoModel,
        );
      },
    ),
    GoRoute(
      path: '/gif_creator',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return GifCreatorScreen(
          video: extra['video'] as VideoModel,
          initialStartMs: extra['startMs'] as int? ?? 0,
        );
      },
    ),
    GoRoute(
      path: '/physical_folder',
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>;
        return PhysicalFolderScreen(
          folderName: extras['folderName'] as String,
          folderPath: extras['folderPath'] as String,
          videos: extras['videos'] as List<VideoModel>,
        );
      },
    ),
    GoRoute(
      path: '/gallery_viewer',
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>;
        return GalleryViewerScreen(
          items: extras['items'] as List<AssetEntity>,
          initialIndex: extras['index'] as int,
        );
      },
    ),
    GoRoute(
      path: '/album_detail',
      builder: (context, state) {
        final extras = state.extra as Map<String, dynamic>;
        return AlbumDetailScreen(
          title: extras['title'] as String,
          items: extras['items'] as List<AssetEntity>,
        );
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/folders',
              builder: (context, state) => const FoldersScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/gallery',
              builder: (context, state) => const GalleryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

