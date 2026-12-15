import '../../../core/state/request_status.dart';

class DraftQuestion {
  final int id;
  final String text;
  final bool? answer;
  const DraftQuestion(this.id, [this.text = '', this.answer]);
}

class ExamManagementState {
  final String title, duration;
  final DateTime? date;
  final bool showScore;
  final List<DraftQuestion> questions;
  final RequestStatus status;

  const ExamManagementState({
    this.title = '',
    this.duration = '',
    this.date,
    this.showScore = true,
    this.questions = const [DraftQuestion(0)],
    this.status = RequestStatus.initial,
  });

  int get minutes => int.tryParse(duration.trim(), radix: 10) ?? 0;
  bool get saving => status == RequestStatus.loading;
  bool get valid =>
      title.trim().isNotEmpty &&
      date != null &&
      minutes > 0 &&
      questions.isNotEmpty &&
      questions.every((q) => q.text.trim().isNotEmpty && q.answer != null);

  ExamManagementState copyWith({
    String? title,
    String? duration,
    DateTime? date,
    bool? showScore,
    List<DraftQuestion>? questions,
    RequestStatus? status,
  }) => ExamManagementState(
    title: title ?? this.title,
    duration: duration ?? this.duration,
    date: date ?? this.date,
    showScore: showScore ?? this.showScore,
    questions: questions ?? this.questions,
    status: status ?? this.status,
  );
}
