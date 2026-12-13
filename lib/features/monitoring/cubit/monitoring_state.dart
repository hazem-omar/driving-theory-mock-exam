import '../data/models/attempt.dart';
import '../data/models/question.dart';

/// Every shape the monitoring screens can be in.
/// "sealed" = these are the ONLY possible states, so Dart can check
/// that the UI handles every one of them.
sealed class MonitoringState {
  const MonitoringState();
}

class MonitoringLoading extends MonitoringState {
  const MonitoringLoading();
}

class MonitoringError extends MonitoringState {
  final String message;
  const MonitoringError(this.message);
}

class MonitoringLoaded extends MonitoringState {
  /// Everyone currently taking the exam (live).
  final List<Attempt> activeAttempts;

  /// The exam's questions (empty on the dashboard).
  final List<Question> questions;

  /// The candidate the examiner is watching.
  final String? selectedId;
  final Attempt? selectedAttempt;
  final bool selectedLoading;

  const MonitoringLoaded({
    required this.activeAttempts,
    required this.questions,
    required this.selectedId,
    required this.selectedAttempt,
    required this.selectedLoading,
  });
}
