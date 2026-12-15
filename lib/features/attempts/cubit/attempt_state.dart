import '../../../core/models/exam_attempt_model.dart';

enum AttemptStatus {
  initial,
  loading,
  inProgress,
  submitting,
  completed,
  failure,
}

class AttemptState {
  final AttemptStatus status;
  final ExamAttemptModel? attempt;
  final int remainingSeconds;
  final String? errorMessage;

  const AttemptState({
    this.status = AttemptStatus.initial,
    this.attempt,
    this.remainingSeconds = 0,
    this.errorMessage,
  });

  AttemptState copyWith({
    AttemptStatus? status,
    ExamAttemptModel? attempt,
    int? remainingSeconds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttemptState(
      status: status ?? this.status,
      attempt: attempt ?? this.attempt,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
