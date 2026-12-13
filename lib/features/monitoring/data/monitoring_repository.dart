import 'package:cloud_firestore/cloud_firestore.dart';
import 'fields.dart';
import 'models/attempt.dart';
import 'models/question.dart';

/// The ONLY class in my part that talks to Firestore.
/// Cubits ask the repository for data; screens never touch Firestore.
class MonitoringRepository {
  MonitoringRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// LIVE list of candidates taking an exam right now.
  /// .snapshots() = a Stream that re-sends data whenever it changes.
  Stream<List<Attempt>> activeAttempts({String? examId}) {
    Query query = _db
        .collection(Fields.attempts)
        .where(Fields.status, isEqualTo: Fields.active);
    if (examId != null) {
      query = query.where(Fields.examId, isEqualTo: examId);
    }
    return query
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Attempt.fromDoc).toList());
  }

  /// LIVE updates for one attempt (current question, answers, status).
  Stream<Attempt?> attempt(String attemptId) {
    return _db
        .collection(Fields.attempts)
        .doc(attemptId)
        .snapshots()
        .map((doc) => doc.exists ? Attempt.fromDoc(doc) : null);
  }

  /// Reads the exam document ONCE (a Future, not a Stream).
  Future<Map<String, dynamic>> examData(String examId) async {
    final doc = await _db.collection(Fields.exams).doc(examId).get();
    return doc.data() ?? {};
  }

  /// Loads the exam's questions, whether Member 2 stored them as a list
  /// inside the exam document or as a "questions" subcollection.
  Future<List<Question>> questions(String examId) async {
    final data = await examData(examId);
    final list = data[Fields.questions];
    if (list is List && list.isNotEmpty) {
      return list
          .map((q) => Question.fromMap(Map<String, dynamic>.from(q as Map)))
          .toList();
    }
    final sub = await _db
        .collection(Fields.exams)
        .doc(examId)
        .collection(Fields.questionsSub)
        .get();
    return sub.docs.map((d) => Question.fromMap(d.data())).toList();
  }

  /// Emits an attempt each time a candidate finishes, quits or times out
  /// AFTER the examiner opened the app. Used for the notification.
  Stream<Attempt> newlyCompleted() {
    final listeningSince = DateTime.now().subtract(const Duration(minutes: 2));
    var isFirstSnapshot = true;

    return _db
        .collection(Fields.attempts)
        .where(Fields.status, whereIn: Fields.doneStatuses)
        .snapshots()
        .expand((snapshot) {
      // The first snapshot contains OLD finished exams: skip them.
      if (isFirstSnapshot) {
        isFirstSnapshot = false;
        return const <Attempt>[];
      }
      // "added" = a document just entered this query, meaning its
      // status just changed from active to finished/quit/timeout.
      return snapshot.docChanges
          .where((change) => change.type == DocumentChangeType.added)
          .map((change) => Attempt.fromDoc(change.doc))
          .where((a) =>
              a.finishedAt == null || a.finishedAt!.isAfter(listeningSince));
    });
  }
}
