import '../data/models/attempt.dart';

sealed class NotificationState {
  const NotificationState();
}

class NotificationIdle extends NotificationState {
  const NotificationIdle();
}

/// A candidate just finished, quit or ran out of time.
class NotificationReceived extends NotificationState {
  final Attempt attempt;
  const NotificationReceived(this.attempt);
}
