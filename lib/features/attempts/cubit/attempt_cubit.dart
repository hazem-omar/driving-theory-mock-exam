import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/models/exam_attempt_model.dart';
import '../../../core/repositories/attempt_repository.dart';
import '../services/exam_timer_service.dart';
import 'attempt_state.dart';
import 'package:flutter/foundation.dart';
class AttemptCubit extends Cubit<AttemptState> {
  final AttemptRepository _repository;
  final ExamTimerService _timerService;

  StreamSubscription<int>? _timerSubscription;
  bool _isFinishing = false;

  AttemptCubit({required this._repository, required this._timerService})
    : super(const AttemptState());

  
Future<void> startAttempt({
    required String examId,
    required String candidateId,
    required int durationMinutes,
  }) async {
    if (state.status == AttemptStatus.loading ||
        state.status == AttemptStatus.inProgress ||
        state.status == AttemptStatus.submitting) {
      return;
    }

    emit(state.copyWith(status: AttemptStatus.loading, clearError: true));

    try {
      debugPrint('ATTEMPT STEP 1: Before getCandidateAttempt');

      ExamAttemptModel? attempt = await _repository.getCandidateAttempt(
        examId: examId,
        candidateId: candidateId,
      );

      debugPrint('ATTEMPT STEP 2: getCandidateAttempt completed');
      debugPrint(
        'ATTEMPT STEP 3: ${attempt == null ? "No existing attempt" : "Existing attempt found"}',
      );

      if (attempt != null && attempt.status != AppConstants.attemptInProgress) {
        throw const AppException(
          message: 'You have already used your attempt for this exam.',
        );
      }

      if (attempt == null) {
        try {
          debugPrint('ATTEMPT STEP 4: Before repository.startAttempt');

          attempt = await _repository.startAttempt(
            examId: examId,
            candidateId: candidateId,
          );

          debugPrint('ATTEMPT STEP 5: repository.startAttempt completed');
        } catch (error, stackTrace) {
          debugPrint('ATTEMPT START ERROR: $error');
          debugPrint('ATTEMPT START STACK: $stackTrace');

          debugPrint('ATTEMPT STEP 6: Checking for concurrent attempt');

          final latestAttempt = await _repository.getCandidateAttempt(
            examId: examId,
            candidateId: candidateId,
          );

          debugPrint('ATTEMPT STEP 7: Concurrent check completed');

          if (latestAttempt == null ||
              latestAttempt.status != AppConstants.attemptInProgress) {
            rethrow;
          }

          attempt = latestAttempt;
        }
      }

      if (isClosed) return;

      final totalSeconds = durationMinutes * 60;
      final elapsedSeconds = DateTime.now()
          .difference(attempt.startedAt)
          .inSeconds;
      final remainingSeconds = totalSeconds - elapsedSeconds;

      emit(
        state.copyWith(
          status: AttemptStatus.inProgress,
          attempt: attempt,
          remainingSeconds: remainingSeconds > 0 ? remainingSeconds : 0,
          clearError: true,
        ),
      );

      if (remainingSeconds <= 0) {
        await timeoutAttempt();
        return;
      }

      await _startTimer(remainingSeconds);

      debugPrint('ATTEMPT STEP 8: Attempt started successfully');
    } catch (error, stackTrace) {
      debugPrint('ATTEMPT FINAL ERROR: $error');
      debugPrint('ATTEMPT FINAL STACK: $stackTrace');

      if (isClosed) return;

      emit(
        state.copyWith(
          status: AttemptStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _startTimer(int seconds) async {
    await _timerSubscription?.cancel();
    _timerSubscription = _timerService.ticks.listen((remainingSeconds) {
      if (isClosed || state.status != AttemptStatus.inProgress) return;

      emit(state.copyWith(remainingSeconds: remainingSeconds));
      if (remainingSeconds == 0) unawaited(timeoutAttempt());
    });
    _timerService.start(seconds);
  }

  Future<void> saveAnswer({
    required String questionId,
    required bool answer,
  }) async {
    final attempt = state.attempt;
    if (attempt == null || state.status != AttemptStatus.inProgress) return;

    try {
      await _repository.saveAnswer(
        attemptId: attempt.id,
        questionId: questionId,
        answer: answer,
      );
      if (isClosed) return;

      final latestAttempt = state.attempt ?? attempt;
      final updatedAnswers = Map<String, bool>.from(latestAttempt.answers)
        ..[questionId] = answer;
      emit(
        state.copyWith(
          attempt: latestAttempt.copyWith(answers: updatedAnswers),
          clearError: true,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> updateCurrentQuestion(String questionId) async {
    final attempt = state.attempt;
    if (attempt == null || state.status != AttemptStatus.inProgress) return;

    try {
      await _repository.updateCurrentQuestion(
        attemptId: attempt.id,
        questionId: questionId,
      );
      if (isClosed) return;

      emit(
        state.copyWith(
          attempt: (state.attempt ?? attempt).copyWith(
            currentQuestionId: questionId,
          ),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> submitAttempt() => _finish(_repository.submitAttempt);

  Future<void> timeoutAttempt() => _finish(_repository.timeoutAttempt);

  Future<void> quitAttempt() => _finish(_repository.quitAttempt);

  Future<void> _finish(
    Future<void> Function(String attemptId) finishAction,
  ) async {
    final attempt = state.attempt;
    if (attempt == null ||
        state.status != AttemptStatus.inProgress ||
        _isFinishing) {
      return;
    }

    _isFinishing = true;
    final previousRemainingSeconds = state.remainingSeconds;
    emit(state.copyWith(status: AttemptStatus.submitting, clearError: true));
    _timerService.stop();

    try {
      await finishAction(attempt.id);
      final result = await _repository.getAttemptResult(attempt.id);
      if (isClosed) return;

      emit(
        state.copyWith(
          status: AttemptStatus.completed,
          attempt: result ?? attempt,
          remainingSeconds: 0,
          clearError: true,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: AttemptStatus.inProgress,
          remainingSeconds: previousRemainingSeconds,
          errorMessage: error.toString(),
        ),
      );
      if (previousRemainingSeconds > 0) {
        await _startTimer(previousRemainingSeconds);
      }
    } finally {
      _isFinishing = false;
    }
  }

  @override
  Future<void> close() async {
    _timerService.stop();
    await _timerSubscription?.cancel();
    await _timerService.dispose();
    return super.close();
  }
}
