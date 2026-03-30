import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static Future<bool> requestStoragePermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.storage,
      Permission.videos,
      Permission.photos,
      Permission.manageExternalStorage,
    ].request();

    bool isStorageGranted = statuses[Permission.storage]?.isGranted ?? false;
    bool isVideosGranted = statuses[Permission.videos]?.isGranted ?? false;
    bool isPhotosGranted = statuses[Permission.photos]?.isGranted ?? false;
    bool isManageGranted = statuses[Permission.manageExternalStorage]?.isGranted ?? false;

    return isStorageGranted || (isVideosGranted || isPhotosGranted) || isManageGranted;
  }
}

