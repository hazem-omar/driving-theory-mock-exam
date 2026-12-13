import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/exam_model.dart';
import '../../../core/repositories/exam_repository.dart';
import 'exam_browsing_state.dart';

class ExamBrowsingCubit extends Cubit<ExamBrowsingState> {
  final ExamRepository _examRepository;
  List<ExamModel> _allExams = [];

  StreamSubscription<List<ExamModel>>? _examsSubscription;

  ExamBrowsingCubit(this._examRepository) : super(const ExamBrowsingState());

  Future<void> loadExams() async {
    emit(state.copyWith(status: ExamBrowsingStatus.loading, clearError: true));

    await _examsSubscription?.cancel();

    try {
      _examsSubscription = _examRepository.getExams().listen(
        (exams) {
          _allExams = exams;
          emit(
            state.copyWith(
              status: ExamBrowsingStatus.success,
              exams: exams,
              clearError: true,
            ),
          );
        },
        onError: (error) {
          emit(
            state.copyWith(
              status: ExamBrowsingStatus.failure,
              errorMessage: error.toString(),
            ),
          );
        },
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: ExamBrowsingStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _examsSubscription?.cancel();
    return super.close();
  }

  Future<void> loadExamsByCategory(String categoryId) async {
    emit(state.copyWith(status: ExamBrowsingStatus.loading, clearError: true));

    await _examsSubscription?.cancel();

    _examsSubscription = _examRepository
        .getExamsByCategory(categoryId)
        .listen(
          (exams) {
            _allExams = exams;
            emit(
              state.copyWith(
                status: ExamBrowsingStatus.success,
                exams: exams,
                clearError: true,
              ),
            );
          },
          onError: (error) {
            emit(
              state.copyWith(
                status: ExamBrowsingStatus.failure,
                errorMessage: error.toString(),
              ),
            );
          },
        );
  }

  void searchExamsByDate(DateTime selectedDate) {
    final filteredExams = state.exams.where((exam) {
      final examDate = exam.date;
      return examDate.year == selectedDate.year &&
          examDate.month == selectedDate.month &&
          examDate.day == selectedDate.day;
    }).toList();

    emit(
      state.copyWith(
        status: ExamBrowsingStatus.success,
        exams: filteredExams,
        clearError: true,
      ),
    );
  }

  void clearDateSearch() {
    emit(
      state.copyWith(
        status: ExamBrowsingStatus.success,
        exams: _allExams,
        clearError: true,
      ),
    );
  }
}
