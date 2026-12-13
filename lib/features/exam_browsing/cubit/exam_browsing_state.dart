import '../../../core/models/exam_model.dart';

enum ExamBrowsingStatus { initial, loading, success, failure }

class ExamBrowsingState {
  final ExamBrowsingStatus status;
  final List<ExamModel> exams;
  final String? errorMessage;

  const ExamBrowsingState({
    this.status = ExamBrowsingStatus.initial,
    this.exams = const [],
    this.errorMessage,
  });

  ExamBrowsingState copyWith({
    ExamBrowsingStatus? status,
    List<ExamModel>? exams,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExamBrowsingState(
      status: status ?? this.status,
      exams: exams ?? this.exams,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
