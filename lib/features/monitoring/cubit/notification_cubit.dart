import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/attempt.dart';
import '../data/monitoring_repository.dart';
import 'notification_state.dart';

/// Listens for completed exams and emits a state for each one.
/// The UI (CompletionNotifier) reacts by showing a dialog.
class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(this._repository) : super(const NotificationIdle()) {
    _sub = _repository.newlyCompleted().listen(_onCompleted);
  }

  final MonitoringRepository _repository;
  StreamSubscription<Attempt>? _sub;

  Future<void> _onCompleted(Attempt attempt) async {
    var ready = attempt;
    // If the score isn't saved yet, wait briefly for it.
    if (attempt.score == null) {
      try {
        final updated = await _repository
            .attempt(attempt.id)
            .firstWhere((a) => a != null && a.score != null)
            .timeout(const Duration(seconds: 5));
        if (updated != null) ready = updated;
      } catch (_) {
        // Timed out: show the notification anyway.
      }
    }
    if (!isClosed) emit(NotificationReceived(ready));
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
