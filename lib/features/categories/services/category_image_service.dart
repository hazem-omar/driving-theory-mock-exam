import 'dart:typed_data';

enum CategoryImageSource { camera, gallery }

class CategoryImage {
  final Uint8List bytes;
  final String contentType;

  const CategoryImage({required this.bytes, required this.contentType});
}

abstract class CategoryImageService {
  Future<CategoryImage?> pickImage(CategoryImageSource source);
  Future<String> uploadImage(CategoryImage image);
  Future<void> deleteImage(String imageUrl);
}
