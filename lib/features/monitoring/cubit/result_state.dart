import '../data/models/attempt.dart';

sealed class ResultState {
  const ResultState();
}

/// Also used while waiting for Member 4 to save the final score.
class ResultLoading extends ResultState {
  const ResultLoading();
}

class ResultError extends ResultState {
  final String message;
  const ResultError(this.message);
}

class ResultReady extends ResultState {
  final Attempt attempt;

  /// The examiner's "Show Final Score" setting for this exam.
  final bool showScore;

  const ResultReady({required this.attempt, required this.showScore});
}
