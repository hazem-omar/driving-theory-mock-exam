import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_exception.dart';
import '../services/category_image_service.dart';

// Handles category image selection and Base64 encoding.
class FirebaseCategoryImageService implements CategoryImageService {
  FirebaseCategoryImageService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  // Keep the original image small to stay safely below Firestore's
  // 1 MiB document size limit after Base64 encoding.
  static const int _maxImageBytes = 400 * 1024;

  static const double _maxDimension = 600;
  static const int _imageQuality = 65;

  @override
  Future<CategoryImage?> pickImage(CategoryImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == CategoryImageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _imageQuality,
      );

      if (file == null) return null;

      return CategoryImage(
        bytes: await file.readAsBytes(),
        contentType: _contentTypeOf(file),
      );
    } catch (_) {
      final sourceName = source == CategoryImageSource.camera
          ? 'camera'
          : 'gallery';

      throw AppException(
        message:
            'Could not open the $sourceName. Check the app permissions and try again.',
      );
    }
  }

  @override
  Future<String> uploadImage(CategoryImage image) async {
    if (image.bytes.isEmpty) {
      throw AppException(message: 'The selected image is empty.');
    }

    if (image.bytes.length > _maxImageBytes) {
      throw AppException(
        message: 'Image is too large. Please choose a smaller image.',
      );
    }

    try {
      final base64Image = base64Encode(image.bytes);

      // Store this complete string in the Firestore category document.
      return 'data:${image.contentType};base64,$base64Image';
    } catch (_) {
      throw AppException(
        message: 'Could not process the selected image. Please try again.',
      );
    }
  }

  @override
  Future<void> deleteImage(String imageUrl) async {
    // No external image file exists.
    // The Base64 image is deleted when its Firestore document is deleted.
  }

  String _contentTypeOf(XFile file) {
    final mimeType = file.mimeType;

    if (mimeType == 'image/png') return 'image/png';
    if (mimeType == 'image/webp') return 'image/webp';

    // image_picker generally returns JPEG after image compression.
    return 'image/jpeg';
  }
}
