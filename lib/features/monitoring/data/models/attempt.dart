import 'package:cloud_firestore/cloud_firestore.dart';

import '../fields.dart';

/// Monitoring view of a Member 4 examAttempts document, optionally enriched
/// with exam metadata and the separate examResults record.
class Attempt {
  final String id;
  final String examId;
  final String examTitle;
  final String candidateId;
  final String status;
  final String? currentQuestionId;
  final Map<String, bool> answers;
  final int totalQuestions;
  final int? score;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? elapsedSeconds;

  const Attempt({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.candidateId,
    required this.status,
    required this.currentQuestionId,
    required this.answers,
    required this.totalQuestions,
    this.score,
    this.startedAt,
    this.endedAt,
    this.elapsedSeconds,
  });

  String get candidateName => candidateId;
  bool get isActive => status == Fields.inProgress;
  bool get isDone => Fields.doneStatuses.contains(status);

  int get secondsTaken {
    if (elapsedSeconds != null) return elapsedSeconds!;
    if (startedAt != null && endedAt != null) {
      return endedAt!.difference(startedAt!).inSeconds;
    }
    return 0;
  }

  Attempt copyWith({
    String? examTitle,
    int? totalQuestions,
    int? score,
  }) {
    return Attempt(
      id: id,
      examId: examId,
      examTitle: examTitle ?? this.examTitle,
      candidateId: candidateId,
      status: status,
      currentQuestionId: currentQuestionId,
      answers: answers,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      score: score ?? this.score,
      startedAt: startedAt,
      endedAt: endedAt,
      elapsedSeconds: elapsedSeconds,
    );
  }

  factory Attempt.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawAnswers = data[Fields.answers];
    final answers = rawAnswers is Map
        ? rawAnswers.map<String, bool>(
            (key, value) => MapEntry(key.toString(), value == true),
          )
        : <String, bool>{};
    final candidateId = data[Fields.candidateId] as String? ?? 'Unknown candidate';

    return Attempt(
      id: doc.id,
      examId: data[Fields.examId] as String? ?? '',
      examTitle: 'Exam',
      candidateId: candidateId,
      status: data[Fields.status] as String? ?? Fields.inProgress,
      currentQuestionId: data[Fields.currentQuestionId] as String?,
      answers: answers,
      totalQuestions: 0,
      startedAt: _toDate(data[Fields.startedAt]),
      endedAt: _toDate(data[Fields.endedAt]),
      elapsedSeconds: (data[Fields.elapsedSeconds] as num?)?.toInt(),
    );
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }
}
