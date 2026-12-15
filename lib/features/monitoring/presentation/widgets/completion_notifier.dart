import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubit/notification_cubit.dart';
import '../../cubit/notification_state.dart';
import '../../data/models/attempt.dart';
import '../../data/monitoring_repository.dart';
import '../../utils/format.dart';

/// Wrap the Examiner's home screen with this. It listens in the
/// background and shows a dialog whenever a candidate completes an exam,
/// on top of whatever screen the examiner is looking at.
class CompletionNotifier extends StatelessWidget {
  final Widget child;
  const CompletionNotifier({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      lazy: false, // start listening immediately, not on first use
      create: (_) => NotificationCubit(MonitoringRepository()),
      // BlocListener = do a one-time ACTION (dialog) when state changes.
      // It does not rebuild any UI.
      child: BlocListener<NotificationCubit, NotificationState>(
        listener: (context, state) {
          if (state is NotificationReceived) {
            _showNotification(context, state.attempt);
          }
        },
        child: child,
      ),
    );
  }

  void _showNotification(BuildContext context, Attempt a) {
    final scoreText =
        a.score == null ? 'not available yet' : '${a.score} / ${a.totalQuestions}';
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.notifications_active),
        title: Text('${a.candidateName} ${statusLabel(a.status)}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Exam: ${a.examTitle}'),
            const SizedBox(height: 8),
            Text('Final score: $scoreText'),
            Text('Time taken: ${formatDuration(a.secondsTaken)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
