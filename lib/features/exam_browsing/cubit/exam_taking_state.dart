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

  // Number of questions that have been answered.
  int get answeredCount {
    return questions
        .where((question) => answers.containsKey(question.id))
        .length;
  }

  // Number of questions that have not been answered.
  int get unansweredCount => questions.length - answeredCount;

  // Check whether the current question has an answer.
  bool get isCurrentQuestionAnswered {
    if (currentQuestionIndex < 0 || currentQuestionIndex >= questions.length) {
      return false;
    }

    return answers.containsKey(questions[currentQuestionIndex].id);
  }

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
