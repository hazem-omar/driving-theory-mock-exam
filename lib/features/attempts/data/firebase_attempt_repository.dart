import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/exam_attempt_model.dart';
import '../../../core/models/answer_key_model.dart';
import '../../../core/repositories/attempt_repository.dart';

class FirebaseAttemptRepository implements AttemptRepository {
  FirebaseAttemptRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _attempts =>
      _firestore.collection(AppConstants.examAttemptsCollection);

  CollectionReference<Map<String, dynamic>> get _exams =>
      _firestore.collection(AppConstants.examsCollection);

  CollectionReference<Map<String, dynamic>> get _results =>
      _firestore.collection(AppConstants.examResultsCollection);

  // A stable ID enforces one attempt document per candidate and exam.
  String _attemptId(String examId, String candidateId) =>
      '${examId}_$candidateId';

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
    final ref = _attempts.doc(attemptId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists ||
          snapshot.data()!['status'] != AppConstants.attemptInProgress) {
        throw const AppException(message: 'This attempt is no longer active.');
      }
      transaction.update(ref, {FieldPath(['answers', questionId]): answer});
    });
  }

  @override
  Future<void> updateCurrentQuestion({
    required String attemptId,
    required String questionId,
  }) async {
    final ref = _attempts.doc(attemptId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (snapshot.exists &&
          snapshot.data()!['status'] == AppConstants.attemptInProgress) {
        transaction.update(ref, {'currentQuestionId': questionId});
      }
    });
  }

  @override
  Future<void> submitAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptSubmitted);

  @override
  Future<void> timeoutAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptTimedOut);

  @override
  Future<void> quitAttempt(String attemptId) =>
      _finishAttempt(attemptId, AppConstants.attemptQuit);

  Future<void> _finishAttempt(
    String attemptId,
    String finalStatus,
  ) async {
    final attemptRef = _attempts.doc(attemptId);

    final finishedData = await _firestore.runTransaction<Map<String, dynamic>?>(
      (transaction) async {
        final attemptSnapshot = await transaction.get(attemptRef);
        if (!attemptSnapshot.exists) {
          throw const AppException(message: 'Attempt not found.');
        }

        final attemptData = attemptSnapshot.data()!;
        final examId = attemptData['examId'] as String;
        final examRef = _exams.doc(examId);
        final examSnapshot = await transaction.get(examRef);
        if (!examSnapshot.exists) {
          throw const AppException(message: 'Exam not found.');
        }

        if (attemptData['status'] != AppConstants.attemptInProgress) {
          return {
            'examId': examId,
            'answers': Map<String, bool>.from(
              attemptData['answers'] as Map? ?? {},
            ),
            'status': attemptData['status'] as String,
            'candidateId': attemptData['candidateId'] as String,
            'elapsedSeconds': attemptData['elapsedSeconds'] as int? ?? 0,
          };
        }

        final startedAt = DateTime.parse(attemptData['startedAt'] as String);
        final endedAt = DateTime.now();
        transaction.update(attemptRef, {
          'status': finalStatus,
          'endedAt': endedAt.toIso8601String(),
          'elapsedSeconds': endedAt.difference(startedAt).inSeconds,
          'notificationStatus': 'pending',
        });
        final activeCount =
            (examSnapshot.data()!['activeAttemptsCount'] as num?)?.toInt() ??
            0;
        if (activeCount <= 0) {
          throw const AppException(
            message: 'Active attempt counter is invalid.',
          );
        }
        transaction.update(examRef, {'activeAttemptsCount': activeCount - 1});
        return {
          'examId': examId,
          'answers': Map<String, bool>.from(
            attemptData['answers'] as Map? ?? {},
          ),
          'status': finalStatus,
          'candidateId': attemptData['candidateId'] as String,
          'elapsedSeconds': endedAt.difference(startedAt).inSeconds,
        };
      },
    );

    if (finishedData == null) return;
    final int finalScore;
    if (finishedData['status'] != AppConstants.attemptQuit) {
      // Answer keys are fetched only after the transaction has made the
      // attempt terminal. This is a university demo compromise: candidates
      // can inspect or modify client code and manipulate result creation.
      final keySnapshot = await _exams
          .doc(finishedData['examId'] as String)
          .collection('answerKeys')
          .get();
      final answerKeys = keySnapshot.docs.map(
        (doc) => AnswerKeyModel.fromMap(doc.id, doc.data()),
      );
      final keysByQuestion = {
        for (final key in answerKeys) key.questionId: key.correctAnswer,
      };
      final answers = Map<String, bool>.from(finishedData['answers'] as Map);
      finalScore = answers.entries
          .where((entry) => keysByQuestion[entry.key] == entry.value)
          .length;
    } else {
      finalScore = 0;
    }

    await _createResultOnce(
      attemptId: attemptId,
      examId: finishedData['examId'] as String,
      candidateId: finishedData['candidateId'] as String,
      score: finalScore,
      elapsedSeconds: finishedData['elapsedSeconds'] as int,
    );
  }

  Future<void> _createResultOnce({
    required String attemptId,
    required String examId,
    required String candidateId,
    required int score,
    required int elapsedSeconds,
  }) async {
    final attemptRef = _attempts.doc(attemptId);
    final resultRef = _results.doc(attemptId);
    await _firestore.runTransaction((transaction) async {
      final attemptSnapshot = await transaction.get(attemptRef);
      final resultSnapshot = await transaction.get(resultRef);
      if (!attemptSnapshot.exists) {
        throw const AppException(message: 'Attempt not found.');
      }
      final attemptData = attemptSnapshot.data()!;
      if (attemptData['status'] == AppConstants.attemptInProgress ||
          ![
            AppConstants.attemptSubmitted,
            AppConstants.attemptTimedOut,
            AppConstants.attemptQuit,
          ].contains(attemptData['status'])) {
        throw const AppException(message: 'Attempt must finish before grading.');
      }
      if (resultSnapshot.exists) return;

      transaction.set(resultRef, {
        'attemptId': attemptId,
        'examId': examId,
        'candidateId': candidateId,
        'score': score,
        'elapsedSeconds': elapsedSeconds,
        'completedAt': Timestamp.now(),
      });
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
    final attempt = ExamAttemptModel.fromMap(snapshot.id, snapshot.data()!);
    final examSnapshot = await _exams.doc(attempt.examId).get();
    if (examSnapshot.data()?['showFinalScore'] != true) return attempt;
    final resultSnapshot = await _results.doc(attemptId).get();
    final resultScore = resultSnapshot.data()?['score'] as int?;
    return resultScore == null ? attempt : attempt.copyWith(score: resultScore);
  }
}
