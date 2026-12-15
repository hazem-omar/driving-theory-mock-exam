import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/repositories/exam_repository.dart';
import 'exam_taking_state.dart';

class ExamTakingCubit extends Cubit<ExamTakingState> {
  final ExamRepository _examRepository;

  // Identifies the latest questions-loading request.
  int _loadRequestId = 0;

  ExamTakingCubit(this._examRepository) : super(const ExamTakingState());

  // Load questions belonging to an exam.
  Future<void> loadQuestions(String examId) async {
    final requestId = ++_loadRequestId;

    emit(
      state.copyWith(
        status: ExamTakingStatus.loading,
        questions: [],
        answers: {},
        currentQuestionIndex: 0,
        clearError: true,
      ),
    );

    try {
      final questions = await _examRepository.getQuestions(examId);

      // Ignore outdated requests or results after closing the Cubit.
      if (isClosed || requestId != _loadRequestId) return;

      emit(
        state.copyWith(
          status: ExamTakingStatus.success,
          questions: questions,
          currentQuestionIndex: 0,
          answers: {},
          clearError: true,
        ),
      );
    } catch (error) {
      if (isClosed || requestId != _loadRequestId) return;

      emit(
        state.copyWith(
          status: ExamTakingStatus.failure,
          questions: [],
          answers: {},
          currentQuestionIndex: 0,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  /// Restores saved answers and the last question opened in this attempt.
  void restoreAttemptProgress({
    required Map<String, bool> answers,
    String? currentQuestionId,
  }) {
    if (state.status != ExamTakingStatus.success) return;

    final questionIds = state.questions.map((question) => question.id).toSet();
    final restoredAnswers = <String, bool>{
      for (final entry in answers.entries)
        if (questionIds.contains(entry.key)) entry.key: entry.value,
    };

    var restoredIndex = 0;
    if (currentQuestionId != null) {
      final index = state.questions.indexWhere(
        (question) => question.id == currentQuestionId,
      );
      if (index >= 0) restoredIndex = index;
    }

    emit(
      state.copyWith(
        answers: restoredAnswers,
        currentQuestionIndex: restoredIndex,
      ),
    );
  }

  // Select True or False for the current question.
  void selectAnswer(bool answer) {
    if (state.status != ExamTakingStatus.success ||
        state.currentQuestionIndex < 0 ||
        state.currentQuestionIndex >= state.questions.length) {
      return;
    }

    final currentQuestion = state.questions[state.currentQuestionIndex];
    final updatedAnswers = Map<String, bool>.from(state.answers);

    updatedAnswers[currentQuestion.id] = answer;

    emit(state.copyWith(answers: updatedAnswers));
  }

  // Move to the next question.
  void nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      emit(
        state.copyWith(currentQuestionIndex: state.currentQuestionIndex + 1),
      );
    }
  }

  // Move to the previous question.
  void previousQuestion() {
    if (state.currentQuestionIndex > 0) {
      emit(
        state.copyWith(currentQuestionIndex: state.currentQuestionIndex - 1),
      );
    }
  }

  // Navigate directly to a specific question.
  void goToQuestion(int index) {
    if (index >= 0 && index < state.questions.length) {
      emit(state.copyWith(currentQuestionIndex: index));
    }
  }

  @override
  Future<void> close() {
    // Invalidate any pending loading request.
    _loadRequestId++;
    return super.close();
  }
}
