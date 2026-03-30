import 'package:photo_manager/photo_manager.dart';

class GalleryScannerService {
  
  static Future<List<AssetEntity>> scanMedia() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (ps.isAuth || ps == PermissionState.limited) {
      final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
        type: RequestType.common, 
        filterOption: FilterOptionGroup(
          orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
        ),
      );
      if (paths.isEmpty) return [];

      
      final AssetPathEntity recent = paths.first;
      
      
      final List<AssetEntity> entities = await recent.getAssetListPaged(page: 0, size: 2000);
      return entities;
    } else {
      PhotoManager.openSetting();
      return [];
    }
  }
}

