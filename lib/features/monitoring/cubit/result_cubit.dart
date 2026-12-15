import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/monitoring_repository.dart';
import 'result_state.dart';

class ResultCubit extends Cubit<ResultState> {
  ResultCubit(
    this._repository, {
    required this.attemptId,
    required this.examId,
  }) : super(const ResultLoading()) {
    load();
  }

  final MonitoringRepository _repository;
  final String attemptId;
  final String examId;

  Future<void> load() async {
    emit(const ResultLoading());
    try {
      final loadedAttempt = await _repository.attemptOnce(attemptId);
      if (loadedAttempt == null) {
        emit(const ResultError('The attempt could not be found.'));
        return;
      }
      var attempt = loadedAttempt;
      if (!attempt.isDone) {
        emit(const ResultError('The attempt has not finished yet.'));
        return;
      }

      final showScore = await _repository.showFinalScore(examId);
      if (showScore) {
        try {
          final score = await _repository.waitForResultScore(
            attemptId,
            timeout: const Duration(seconds: 8),
          );
          if (score != null) attempt = attempt.copyWith(score: score);
        } on TimeoutException {
          // Render the completed attempt and let the candidate retry score load.
        }
      }
      if (!isClosed) {
        emit(ResultReady(attempt: attempt, showScore: showScore));
      }
    } catch (error) {
      if (!isClosed) emit(ResultError(error.toString()));
    }
  }
}
