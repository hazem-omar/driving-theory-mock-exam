import 'dart:math';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_exception.dart';
import '../services/category_image_service.dart';

class FirebaseCategoryImageService implements CategoryImageService {
  FirebaseCategoryImageService({FirebaseStorage? storage, ImagePicker? picker})
    : _storage = storage ?? FirebaseStorage.instance,
      _picker = picker ?? ImagePicker();

  static const String _folder = 'category_images';

  static const double _maxDimension = 1280;
  static const int _imageQuality = 85;

  final FirebaseStorage _storage;
  final ImagePicker _picker;
  final Random _random = Random();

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
    try {
      final reference = _storage.ref(
        '$_folder/${_uniqueFileName(image.contentType)}',
      );

      await reference.putData(
        image.bytes,
        SettableMetadata(contentType: image.contentType),
      );

      return await reference.getDownloadURL();
    } on FirebaseException catch (e) {
      throw AppException(message: _uploadMessage(e.code), code: e.code);
    }
  }

  @override
  Future<void> deleteImage(String imageUrl) async {
    try {
      await _storage.refFromURL(imageUrl).delete();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return;

      throw AppException(
        message: 'Could not delete the category image.',
        code: e.code,
      );
    }
  }

  String _contentTypeOf(XFile file) {
    final mimeType = file.mimeType;
    if (mimeType != null && mimeType.startsWith('image/')) return mimeType;

    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';

    return 'image/jpeg';
  }

  String _uniqueFileName(String contentType) {
    final extension = switch (contentType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/gif' => 'gif',
      _ => 'jpg',
    };
    final timestamp = DateTime.now().microsecondsSinceEpoch;

    return '${timestamp}_${_random.nextInt(1000000000)}.$extension';
  }

  String _uploadMessage(String code) {
    return switch (code) {
      'unauthorized' ||
      'unauthenticated' => 'You do not have permission to upload images.',
      'canceled' => 'The image upload was canceled.',
      'retry-limit-exceeded' || 'network-request-failed' =>
        'Network error. Check your connection and try again.',
      _ => 'Could not upload the image. Please try again.',
    };
  }
}
