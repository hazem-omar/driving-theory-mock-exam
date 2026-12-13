import '../../../core/models/question_model.dart';

enum ExamTakingStatus { initial, loading, success, failure }

class ExamTakingState {
  final ExamTakingStatus status;
  final List<QuestionModel> questions;
  final int currentQuestionIndex;
  final Map<String, bool> answers;
  final String? errorMessage;

  const ExamTakingState({
    this.status = ExamTakingStatus.initial,
    this.questions = const [],
    this.currentQuestionIndex = 0,
    this.answers = const {},
    this.errorMessage,
  });

  ExamTakingState copyWith({
    ExamTakingStatus? status,
    List<QuestionModel>? questions,
    int? currentQuestionIndex,
    Map<String, bool>? answers,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExamTakingState(
      status: status ?? this.status,
      questions: questions ?? this.questions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      answers: answers ?? this.answers,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
