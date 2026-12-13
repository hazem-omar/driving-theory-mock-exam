import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/repositories/exam_repository.dart';
import 'exam_taking_state.dart';

class ExamTakingCubit extends Cubit<ExamTakingState> {
  final ExamRepository _examRepository;

  ExamTakingCubit(this._examRepository) : super(const ExamTakingState());

  // Load exam questions
  Future<void> loadQuestions(String examId) async {
    emit(state.copyWith(status: ExamTakingStatus.loading, clearError: true));

    try {
      final questions = await _examRepository.getQuestions(examId);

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
      emit(
        state.copyWith(
          status: ExamTakingStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  // Select True or False
  void selectAnswer(bool answer) {
    if (state.questions.isEmpty) return;

    final currentQuestion = state.questions[state.currentQuestionIndex];

    final updatedAnswers = Map<String, bool>.from(state.answers);

    updatedAnswers[currentQuestion.id] = answer;

    emit(state.copyWith(answers: updatedAnswers));
  }

  // Move to next question
  void nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      emit(
        state.copyWith(currentQuestionIndex: state.currentQuestionIndex + 1),
      );
    }
  }

  // Move to previous question
  void previousQuestion() {
    if (state.currentQuestionIndex > 0) {
      emit(
        state.copyWith(currentQuestionIndex: state.currentQuestionIndex - 1),
      );
    }
  }

  // Jump to a specific question
  void goToQuestion(int index) {
    if (index >= 0 && index < state.questions.length) {
      emit(state.copyWith(currentQuestionIndex: index));
    }
  }
}
