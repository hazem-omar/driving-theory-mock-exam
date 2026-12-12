import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/models/category_model.dart';
import '../../../core/repositories/category_repository.dart';
import '../../../core/state/request_status.dart';
import '../services/category_image_service.dart';
import 'category_state.dart';

class CategoryCubit extends Cubit<CategoryState> {
  CategoryCubit({
    required CategoryRepository categoryRepository,
    required CategoryImageService imageService,
  }) : _categoryRepository = categoryRepository,
       _imageService = imageService,
       super(const CategoryState());

  static const String _genericError = 'Something went wrong. Please try again.';

  final CategoryRepository _categoryRepository;
  final CategoryImageService _imageService;

  StreamSubscription<List<CategoryModel>>? _subscription;

  // Start (or restart) listening to the categories
  Future<void> loadCategories() async {
    emit(state.copyWith(status: RequestStatus.loading));

    await _subscription?.cancel();
    if (isClosed) return;

    _subscription = _categoryRepository.getCategories().listen(
      (categories) {
        emit(
          state.copyWith(status: RequestStatus.success, categories: categories),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            status: RequestStatus.error,
            errorMessage: _messageOf(error),
          ),
        );
      },
    );
  }

  // Pick an image for the category being created
  Future<void> pickImage(CategoryImageSource source) async {
    if (state.isCreating) return;

    try {
      final image = await _imageService.pickImage(source);
      // Null means the user cancelled, keep the current selection
      if (isClosed || image == null) return;

      emit(
        state.copyWith(
          selectedImage: image,
          createStatus: RequestStatus.initial,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          createStatus: RequestStatus.error,
          createError: _messageOf(error),
        ),
      );
    }
  }

  // Clear the add category form (call when the form is opened)
  void resetCreateForm() {
    emit(
      state.copyWith(
        createStatus: RequestStatus.initial,
        clearSelectedImage: true,
      ),
    );
  }

  // Upload the selected image, then create the category
  Future<void> createCategory({required String name}) async {
    if (state.isCreating) return;

    final trimmedName = name.trim();
    final image = state.selectedImage;

    if (trimmedName.isEmpty) {
      emit(
        state.copyWith(
          createStatus: RequestStatus.error,
          createError: 'Category name is required.',
        ),
      );
      return;
    }

    if (image == null) {
      emit(
        state.copyWith(
          createStatus: RequestStatus.error,
          createError: 'Please select an image for the category.',
        ),
      );
      return;
    }

    emit(state.copyWith(createStatus: RequestStatus.loading));

    String? uploadedUrl;

    try {
      uploadedUrl = await _imageService.uploadImage(image);

      // The repository generates the document ID, so the id is left empty
      await _categoryRepository.createCategory(
        CategoryModel(id: '', name: trimmedName, imageUrl: uploadedUrl),
      );

      if (isClosed) return;
      emit(
        state.copyWith(
          createStatus: RequestStatus.success,
          clearSelectedImage: true,
        ),
      );
    } catch (error) {
      if (uploadedUrl != null) await _deleteImageQuietly(uploadedUrl);

      if (isClosed) return;
      emit(
        state.copyWith(
          createStatus: RequestStatus.error,
          createError: _messageOf(error),
        ),
      );
    }
  }

  // Delete the category, then its image
  Future<void> deleteCategory(CategoryModel category) async {
    if (state.isDeleting) return;

    emit(state.copyWith(deleteStatus: RequestStatus.loading));

    try {
      await _categoryRepository.deleteCategory(category.id);

      await _deleteImageQuietly(category.imageUrl);

      if (isClosed) return;
      emit(state.copyWith(deleteStatus: RequestStatus.success));
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          deleteStatus: RequestStatus.error,
          deleteError: _messageOf(error),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  Future<void> _deleteImageQuietly(String imageUrl) async {
    try {
      await _imageService.deleteImage(imageUrl);
    } catch (_) {
      // Best effort only
    }
  }

  String _messageOf(Object error) {
    return error is AppException ? error.message : _genericError;
  }
}
