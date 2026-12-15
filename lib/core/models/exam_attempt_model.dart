class ExamAttemptModel {
  final String id;
  final String examId;
  final String candidateId;
  final Map<String, bool> answers;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? currentQuestionId;
  final int? score;
  final int? elapsedSeconds;
  final String status;

  const ExamAttemptModel({
    required this.id,
    required this.examId,
    required this.candidateId,
    required this.answers,
    required this.startedAt,
    this.endedAt,
    this.currentQuestionId,
    this.score,
    this.elapsedSeconds,
    required this.status,
  });

  ExamAttemptModel copyWith({
    Map<String, bool>? answers,
    String? currentQuestionId,
    String? status,
    int? score,
    int? elapsedSeconds,
    DateTime? endedAt,
  }) {
    return ExamAttemptModel(
      id: id,
      examId: examId,
      candidateId: candidateId,
      answers: answers ?? this.answers,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      currentQuestionId: currentQuestionId ?? this.currentQuestionId,
      score: score ?? this.score,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'examId': examId,
      'candidateId': candidateId,
      'answers': answers,
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
      'currentQuestionId': currentQuestionId,
      if (score != null) 'score': score,
      'elapsedSeconds': elapsedSeconds,
      'status': status,
    };
  }

  factory ExamAttemptModel.fromMap(String id, Map<String, dynamic> map) {
    return ExamAttemptModel(
      id: id,
      examId: map['examId'] as String,
      candidateId: map['candidateId'] as String,
      answers: Map<String, bool>.from(map['answers'] as Map),
      startedAt: DateTime.parse(map['startedAt'] as String),
      endedAt: map['endedAt'] == null
          ? null
          : DateTime.parse(map['endedAt'] as String),
      currentQuestionId: map['currentQuestionId'] as String?,
      score: map['score'] as int?,
      elapsedSeconds: map['elapsedSeconds'] as int?,
      status: map['status'] as String,
    );
  }
}
