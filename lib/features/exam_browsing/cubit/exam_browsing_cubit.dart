import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/exam_model.dart';
import '../../../core/repositories/exam_repository.dart';
import 'exam_browsing_state.dart';

class ExamBrowsingCubit extends Cubit<ExamBrowsingState> {
  final ExamRepository _examRepository;

  // Keep the original exams list before applying date filters.
  List<ExamModel> _allExams = [];

  StreamSubscription<List<ExamModel>>? _examsSubscription;

  // Identifies the latest loading request to ignore outdated stream events.
  int _requestId = 0;

  ExamBrowsingCubit(this._examRepository) : super(const ExamBrowsingState());

  // Load all available exams.
  Future<void> loadExams() async {
    await _subscribeToExams(() => _examRepository.getExams());
  }

  // Load exams belonging to a specific category.
  Future<void> loadExamsByCategory(String categoryId) async {
    await _subscribeToExams(
      () => _examRepository.getExamsByCategory(categoryId),
    );
  }

  // Subscribe to an exam stream and handle its states.
  Future<void> _subscribeToExams(
    Stream<List<ExamModel>> Function() streamFactory,
  ) async {
    final currentRequestId = ++_requestId;

    emit(state.copyWith(status: ExamBrowsingStatus.loading, clearError: true));

    // Cancel the previous subscription before starting a new one.
    await _examsSubscription?.cancel();

    // Ignore this request if another request started while cancellation was
    // in progress, or if the Cubit has already been closed.
    if (isClosed || currentRequestId != _requestId) return;

    try {
      _examsSubscription = streamFactory().listen(
        (exams) {
          // Ignore outdated events from previous subscriptions.
          if (isClosed || currentRequestId != _requestId) return;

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
          if (isClosed || currentRequestId != _requestId) return;

          emit(
            state.copyWith(
              status: ExamBrowsingStatus.failure,
              errorMessage: error.toString(),
            ),
          );
        },
      );
    } catch (error) {
      if (isClosed || currentRequestId != _requestId) return;

      emit(
        state.copyWith(
          status: ExamBrowsingStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  // Filter the original exams list by the selected date.
  void searchExamsByDate(DateTime selectedDate) {
    final filteredExams = _allExams.where((exam) {
      final examDate = exam.date.toLocal();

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

  // Restore all exams after clearing the date filter.
  void clearDateSearch() {
    emit(
      state.copyWith(
        status: ExamBrowsingStatus.success,
        exams: _allExams,
        clearError: true,
      ),
    );
  }

  @override
  Future<void> close() async {
    // Invalidate pending requests before closing the Cubit.
    _requestId++;

    await _examsSubscription?.cancel();

    return super.close();
  }
}
