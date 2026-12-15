import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'fields.dart';
import 'models/attempt.dart';
import 'models/question.dart';

/// Firestore access used by the monitoring and candidate result features.
class MonitoringRepository {
  MonitoringRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  final Map<String, Future<_ExamInfo>> _examInfoCache = {};

  CollectionReference<Map<String, dynamic>> get _attempts =>
      _db.collection(Fields.attempts);
  CollectionReference<Map<String, dynamic>> get _exams =>
      _db.collection(Fields.exams);
  CollectionReference<Map<String, dynamic>> get _results =>
      _db.collection(Fields.results);

  Stream<List<Attempt>> activeAttempts({String? examId}) {
    Query<Map<String, dynamic>> query = _attempts;
    if (examId != null) {
      query = query.where(Fields.examId, isEqualTo: examId);
    } else {
      query = query.where(Fields.status, isEqualTo: Fields.inProgress);
    }
    return query.snapshots().asyncMap(
      (snapshot) async {
        final docs = snapshot.docs.where((doc) {
          return doc.data()[Fields.status] == Fields.inProgress;
        });
        return Future.wait(docs.map(_decorate));
      },
    );
  }

  Stream<Attempt?> attempt(String attemptId) {
    return _attempts.doc(attemptId).snapshots().asyncMap(
      (doc) => doc.exists ? _decorate(doc) : null,
    );
  }

  Future<Attempt?> attemptOnce(String attemptId) async {
    final doc = await _attempts.doc(attemptId).get();
    return doc.exists ? _decorate(doc) : null;
  }

  Future<Attempt> enrich(Attempt attempt) async {
    final info = await _examInfo(attempt.examId);
    return attempt.copyWith(
      examTitle: info.title,
      totalQuestions: info.questions.length,
    );
  }

  Future<Map<String, dynamic>> examData(String examId) async {
    final doc = await _exams.doc(examId).get();
    return doc.data() ?? <String, dynamic>{};
  }

  Future<bool> showFinalScore(String examId) async {
    final data = await examData(examId);
    return data[Fields.showFinalScore] == true;
  }

  Future<List<Question>> questions(String examId) async {
    final snapshot = await _exams
        .doc(examId)
        .collection(Fields.questionsSub)
        .get();
    final docs = [...snapshot.docs]..sort((a, b) => a.id.compareTo(b.id));
    return docs.map((doc) => Question.fromDoc(doc.id, doc.data())).toList();
  }

  Stream<int?> resultScore(String attemptId) {
    return _results.doc(attemptId).snapshots().map((doc) {
      final value = doc.data()?[Fields.score];
      return value is num ? value.toInt() : null;
    });
  }

  Future<int?> waitForResultScore(
    String attemptId, {
    required Duration timeout,
  }) async {
    final completer = Completer<int?>();
    final subscription = resultScore(attemptId).listen(
      (score) {
        if (score != null && !completer.isCompleted) completer.complete(score);
      },
      onError: (Object error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
    );
    try {
      return await completer.future.timeout(timeout);
    } finally {
      await subscription.cancel();
    }
  }

  /// Skips old completions but retains a new completion during startup sync.
  Stream<Attempt> newlyCompleted() {
    var firstSnapshot = true;
    final seenIds = <String>{};
    final listeningSince = DateTime.now();
    return _attempts
        .where(Fields.status, whereIn: Fields.doneStatuses)
        .snapshots()
        .expand((snapshot) {
          if (firstSnapshot) {
            final freshDocs = snapshot.docs.where(
              (doc) => seenIds.add(doc.id),
            );
            final justCompleted = freshDocs
                .map(Attempt.fromDoc)
                .where(
                  (attempt) =>
                      attempt.endedAt != null &&
                      !attempt.endedAt!.isBefore(listeningSince),
                )
                .toList();
            if (!snapshot.metadata.isFromCache) firstSnapshot = false;
            return justCompleted;
          }

          return snapshot.docChanges
              .where((change) => change.type == DocumentChangeType.added)
              .where((change) => seenIds.add(change.doc.id))
              .map((change) => Attempt.fromDoc(change.doc));
        });
  }

  Future<Attempt> _decorate(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final attempt = Attempt.fromDoc(doc);
    final info = await _examInfo(attempt.examId);
    return attempt.copyWith(
      examTitle: info.title,
      totalQuestions: info.questions.length,
    );
  }

  Future<_ExamInfo> _examInfo(String examId) {
    return _examInfoCache.putIfAbsent(examId, () async {
      try {
        final examFuture = _exams.doc(examId).get();
        final questionsFuture = questions(examId);
        final values = await Future.wait<Object>([examFuture, questionsFuture]);
        final exam = values[0] as DocumentSnapshot<Map<String, dynamic>>;
        final examData = exam.data() ?? <String, dynamic>{};
        final title = examData[Fields.title] as String?;
        return _ExamInfo(
          title: title?.trim().isNotEmpty == true ? title! : 'Exam $examId',
          questions: values[1] as List<Question>,
        );
      } catch (_) {
        _examInfoCache.remove(examId);
        rethrow;
      }
    });
  }
}

class _ExamInfo {
  final String title;
  final List<Question> questions;
  const _ExamInfo({
    required this.title,
    required this.questions,
  });
}
