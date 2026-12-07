import '../models/exam_attempt_model.dart';

abstract class AttemptRepository {
  // Start a new exam attempt
  Future<ExamAttemptModel> startAttempt({
    required String examId,
    required String candidateId,
  });

  // Get a candidate's attempt for an exam
  Future<ExamAttemptModel?> getCandidateAttempt({
    required String examId,
    required String candidateId,
  });

  // Update a candidate's answer
  Future<void> saveAnswer({
    required String attemptId,
    required String questionId,
    required bool answer,
  });

  // Update the current question being viewed
  Future<void> updateCurrentQuestion({
    required String attemptId,
    required String questionId,
  });

  // Submit an attempt
  Future<void> submitAttempt(String attemptId);

  // Handle an expired exam timer
  Future<void> timeoutAttempt(String attemptId);

  // Handle a candidate quitting the exam
  Future<void> quitAttempt(String attemptId);

  // Monitor attempts for a specific exam in real time
  Stream<List<ExamAttemptModel>> watchExamAttempts(String examId);

  // Get the final result of an attempt
  Future<ExamAttemptModel?> getAttemptResult(String attemptId);
}
