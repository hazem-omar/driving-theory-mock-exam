import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/exam_attempt_model.dart';
import '../../../core/repositories/attempt_repository.dart';

class FirebaseAttemptRepository implements AttemptRepository {
  FirebaseAttemptRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _attempts =>
      _firestore.collection(AppConstants.examAttemptsCollection);

  CollectionReference<Map<String, dynamic>> get _exams =>
      _firestore.collection(AppConstants.examsCollection);

  // A stable ID enforces one attempt document per candidate and exam.
  String _attemptId(String examId, String candidateId) =>
      base64Url.encode(utf8.encode('$examId:$candidateId')).replaceAll('=', '');

  @override
  Future<ExamAttemptModel> startAttempt({
    required String examId,
    required String candidateId,
  }) async {
    final attemptId = _attemptId(examId, candidateId);
    final attemptRef = _attempts.doc(attemptId);
    final examRef = _exams.doc(examId);

    return _firestore.runTransaction((transaction) async {
      final attemptSnapshot = await transaction.get(attemptRef);
      final examSnapshot = await transaction.get(examRef);

      if (!examSnapshot.exists) {
        throw const AppException(message: 'Exam not found.');
      }
      if (attemptSnapshot.exists) {
        throw const AppException(
          message: 'You have already used your attempt for this exam.',
        );
      }

      final examData = examSnapshot.data()!;
      final activeCount =
          (examData['activeAttemptsCount'] as num?)?.toInt() ?? 0;
      if (activeCount >= 2) {
        throw const AppException(
          message: 'This exam already has two active candidates.',
        );
      }

      final attempt = ExamAttemptModel(
        id: attemptId,
        examId: examId,
        candidateId: candidateId,
        answers: const {},
        startedAt: DateTime.now(),
        status: AppConstants.attemptInProgress,
      );

      transaction.set(attemptRef, attempt.toMap());
      transaction.update(examRef, {'activeAttemptsCount': activeCount + 1});
      return attempt;
    });
  }

  @override
  Future<ExamAttemptModel?> getCandidateAttempt({
    required String examId,
    required String candidateId,
  }) async {
    final snapshot = await _attempts.doc(_attemptId(examId, candidateId)).get();
    if (!snapshot.exists) return null;
    return ExamAttemptModel.fromMap(snapshot.id, snapshot.data()!);
  }

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    required bool answer,
  }) async {
    await _attempts.doc(attemptId).update({
      FieldPath(['answers', questionId]): answer,
    });
  }

  @override
  Future<void> updateCurrentQuestion({
    required String attemptId,
    required String questionId,
  }) async {
    await _attempts.doc(attemptId).update({'currentQuestionId': questionId});
  }

  @override
  Future<void> submitAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptSubmitted);

  @override
  Future<void> timeoutAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptTimedOut);

  @override
  Future<void> quitAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptQuit, score: 0);

  Future<void> _finishAttempt(
    String attemptId,
    String finalStatus, {
    int? score,
  }) async {
    final attemptRef = _attempts.doc(attemptId);

    await _firestore.runTransaction((transaction) async {
      final attemptSnapshot = await transaction.get(attemptRef);
      if (!attemptSnapshot.exists) {
        throw const AppException(message: 'Attempt not found.');
      }

      final attemptData = attemptSnapshot.data()!;
      if (attemptData['status'] != AppConstants.attemptInProgress) return;

      final examRef = _exams.doc(attemptData['examId'] as String);
      final examSnapshot = await transaction.get(examRef);
      final startedAt = DateTime.parse(attemptData['startedAt'] as String);
      final endedAt = DateTime.now();
      final updates = <String, dynamic>{
        'status': finalStatus,
        'endedAt': endedAt.toIso8601String(),
        'elapsedSeconds': endedAt.difference(startedAt).inSeconds,
        'score': ?score,
      };

      transaction.update(attemptRef, updates);
      if (examSnapshot.exists) {
        final activeCount =
            (examSnapshot.data()!['activeAttemptsCount'] as num?)?.toInt() ?? 0;
        transaction.update(examRef, {
          'activeAttemptsCount': activeCount > 0 ? activeCount - 1 : 0,
        });
      }
    });
  }

  @override
  Stream<List<ExamAttemptModel>> watchExamAttempts(String examId) {
    return _attempts
        .where('examId', isEqualTo: examId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExamAttemptModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<ExamAttemptModel?> getAttemptResult(String attemptId) async {
    final snapshot = await _attempts.doc(attemptId).get();
    if (!snapshot.exists) return null;
    return ExamAttemptModel.fromMap(snapshot.id, snapshot.data()!);
  }
}
