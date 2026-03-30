enum GalleryItemType { image, video }

class GalleryItem {
  final String path;
  final GalleryItemType type;
  final DateTime modifiedDate;

  GalleryItem({
    required this.path,
    required this.type,
    required this.modifiedDate,
  });
}

