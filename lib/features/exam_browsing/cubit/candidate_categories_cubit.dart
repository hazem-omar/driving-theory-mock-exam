import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/category_model.dart';
import '../../../core/repositories/category_repository.dart';
import 'candidate_categories_state.dart';

class CandidateCategoriesCubit extends Cubit<CandidateCategoriesState> {
  final CategoryRepository _categoryRepository;

  StreamSubscription<List<CategoryModel>>? _subscription;

  CandidateCategoriesCubit(this._categoryRepository)
    : super(const CandidateCategoriesState());

  Future<void> loadCategories() async {
    emit(state.copyWith(status: CandidateCategoriesStatus.loading));

    await _subscription?.cancel();

    _subscription = _categoryRepository.getCategories().listen(
      (categories) {
        emit(
          state.copyWith(
            status: CandidateCategoriesStatus.success,
            categories: categories,
          ),
        );
      },
      onError: (error) {
        emit(
          state.copyWith(
            status: CandidateCategoriesStatus.failure,
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
