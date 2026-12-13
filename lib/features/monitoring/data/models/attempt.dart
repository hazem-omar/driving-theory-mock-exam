import 'package:cloud_firestore/cloud_firestore.dart';
import '../fields.dart';

/// One candidate's attempt at one exam (a document in "attempts").
class Attempt {
  final String id;
  final String examId;
  final String examTitle;
  final String candidateName;
  final String status;
  final int currentQuestionIndex;
  final Map<String, bool> answers;
  final int totalQuestions;
  final int? score;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int? timeTakenSeconds;

  const Attempt({
    required this.id,
    required this.examId,
    required this.examTitle,
    required this.candidateName,
    required this.status,
    required this.currentQuestionIndex,
    required this.answers,
    required this.totalQuestions,
    this.score,
    this.startedAt,
    this.finishedAt,
    this.timeTakenSeconds,
  });

  bool get isActive => status == Fields.active;
  bool get isDone => Fields.doneStatuses.contains(status);

  /// Uses the saved time if Member 4 stored it, otherwise works it out.
  int get secondsTaken {
    if (timeTakenSeconds != null) return timeTakenSeconds!;
    if (startedAt != null && finishedAt != null) {
      return finishedAt!.difference(startedAt!).inSeconds;
    }
    return 0;
  }

  /// Converts a Firestore document into an Attempt object.
  factory Attempt.fromDoc(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rawAnswers = (data[Fields.answers] as Map?) ?? {};
    return Attempt(
      id: doc.id,
      examId: data[Fields.examId] ?? '',
      examTitle: data[Fields.examTitle] ?? 'Exam',
      candidateName: data[Fields.candidateName] ?? 'Candidate',
      status: data[Fields.status] ?? Fields.active,
      currentQuestionIndex:
          (data[Fields.currentQuestionIndex] as num?)?.toInt() ?? 0,
      answers: rawAnswers.map((k, v) => MapEntry(k.toString(), v == true)),
      totalQuestions: (data[Fields.totalQuestions] as num?)?.toInt() ?? 0,
      score: (data[Fields.score] as num?)?.toInt(),
      startedAt: _toDate(data[Fields.startedAt]),
      finishedAt: _toDate(data[Fields.finishedAt]),
      timeTakenSeconds: (data[Fields.timeTakenSeconds] as num?)?.toInt(),
    );
  }

  /// Accepts either a Firestore Timestamp or milliseconds.
  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }
}
