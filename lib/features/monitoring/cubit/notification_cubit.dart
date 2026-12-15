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
    try {
      ready = await _repository.enrich(attempt);
    } catch (_) {
      // The completion itself should still be reported if exam metadata fails.
    }
    try {
      final score = await _repository.waitForResultScore(
        attempt.id,
        timeout: const Duration(seconds: 8),
      );
      ready = ready.copyWith(score: score);
    } on TimeoutException {
      // Show completion even if result creation is delayed or fails.
    } catch (_) {
      // Result access should not prevent the completion notification.
    }
    if (!isClosed) emit(NotificationReceived(ready));
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
