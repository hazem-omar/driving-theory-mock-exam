import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/fields.dart';
import '../data/models/attempt.dart';
import '../data/monitoring_repository.dart';
import 'result_state.dart';

/// Prepares the candidate's result: reads the exam's Show Final Score
/// setting once, then watches the attempt until the score is saved.
class ResultCubit extends Cubit<ResultState> {
  ResultCubit(
    this._repository, {
    required this.attemptId,
    required this.examId,
  }) : super(const ResultLoading()) {
    _start();
  }

  final MonitoringRepository _repository;
  final String attemptId;
  final String examId;
  StreamSubscription<Attempt?>? _sub;

  Future<void> _start() async {
    try {
      final exam = await _repository.examData(examId);
      final showScore = exam[Fields.showFinalScore] == true;
      if (isClosed) return; // the screen was left while we were loading

      _sub = _repository.attempt(attemptId).listen(
        (attempt) {
          if (isClosed) return;
          // Not finished or score not saved yet: keep showing "Submitting".
          if (attempt == null || !attempt.isDone || attempt.score == null) {
            emit(const ResultLoading());
          } else {
            emit(ResultReady(attempt: attempt, showScore: showScore));
          }
        },
        onError: (Object e) {
          if (!isClosed) emit(ResultError(e.toString()));
        },
      );
    } catch (e) {
      if (!isClosed) emit(ResultError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
