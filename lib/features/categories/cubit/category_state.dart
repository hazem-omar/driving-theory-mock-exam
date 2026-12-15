import '../../../core/models/category_model.dart';
import '../../../core/state/request_status.dart';
import '../services/category_image_service.dart';

class CategoryState {
  final RequestStatus status;
  final List<CategoryModel> categories;
  final String? errorMessage;

  // Add category form: the picked image and the progress of the request
  final CategoryImage? selectedImage;
  final RequestStatus createStatus;
  final String? createError;

  // Delete category request
  final RequestStatus deleteStatus;
  final String? deleteError;

  const CategoryState({
    this.status = RequestStatus.initial,
    this.categories = const [],
    this.errorMessage,
    this.selectedImage,
    this.createStatus = RequestStatus.initial,
    this.createError,
    this.deleteStatus = RequestStatus.initial,
    this.deleteError,
  });

  bool get isCreating => createStatus == RequestStatus.loading;

  bool get isDeleting => deleteStatus == RequestStatus.loading;

  CategoryState copyWith({
    RequestStatus? status,
    List<CategoryModel>? categories,
    String? errorMessage,
    CategoryImage? selectedImage,
    bool clearSelectedImage = false,
    RequestStatus? createStatus,
    String? createError,
    RequestStatus? deleteStatus,
    String? deleteError,
  }) {
    return CategoryState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      errorMessage: errorMessage ?? this.errorMessage,
      selectedImage: clearSelectedImage
          ? null
          : (selectedImage ?? this.selectedImage),
      createStatus: createStatus ?? this.createStatus,
      createError: createError ?? this.createError,
      deleteStatus: deleteStatus ?? this.deleteStatus,
      deleteError: deleteError ?? this.deleteError,
    );
  }
}
