import '../../../core/models/category_model.dart';

enum CandidateCategoriesStatus { initial, loading, success, failure }

class CandidateCategoriesState {
  final CandidateCategoriesStatus status;
  final List<CategoryModel> categories;
  final String? errorMessage;

  const CandidateCategoriesState({
    this.status = CandidateCategoriesStatus.initial,
    this.categories = const [],
    this.errorMessage,
  });

  CandidateCategoriesState copyWith({
    CandidateCategoriesStatus? status,
    List<CategoryModel>? categories,
    String? errorMessage,
  }) {
    return CandidateCategoriesState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      errorMessage: errorMessage,
    );
  }
}
