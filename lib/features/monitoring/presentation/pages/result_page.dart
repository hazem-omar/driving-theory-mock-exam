import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubit/result_cubit.dart';
import '../../cubit/result_state.dart';
import '../../data/fields.dart';
import '../../data/models/attempt.dart';
import '../../data/monitoring_repository.dart';
import '../../utils/format.dart';
import '../widgets/state_message.dart';

/// Shown to the candidate after Submit, Quit or timeout (Member 4
/// navigates here). Shows the score only if the exam allows it.
class ResultPage extends StatelessWidget {
  final String attemptId;
  final String examId;

  const ResultPage({super.key, required this.attemptId, required this.examId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ResultCubit(
        MonitoringRepository(),
        attemptId: attemptId,
        examId: examId,
      ),
      child: PopScope(
        canPop: false, // back button must not return into the exam
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Exam result'),
            automaticallyImplyLeading: false,
          ),
          body: BlocBuilder<ResultCubit, ResultState>(
            builder: (context, state) {
              return switch (state) {
                ResultLoading() => const StateMessage(
                    icon: Icons.hourglass_top,
                    text: 'Submitting your exam…',
                    showSpinner: true,
                  ),
                ResultError(:final message) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StateMessage(
                          icon: Icons.error_outline,
                          text: 'Could not load your result.\n$message',
                        ),
                        FilledButton.tonal(
                          onPressed: () => context.read<ResultCubit>().load(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ResultReady(:final attempt, :final showScore) =>
                  _ResultBody(attempt: attempt, showScore: showScore),
              };
            },
          ),
        ),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  final Attempt attempt;
  final bool showScore;
  const _ResultBody({required this.attempt, required this.showScore});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    IconData icon = Icons.check_circle;
    Color color = Colors.green;
    String headline = 'Exam submitted';
    if (attempt.status == Fields.timedOut) {
      icon = Icons.timer_off;
      color = Colors.orange;
      headline = 'Time is up. Your answers were submitted.';
    } else if (attempt.status == Fields.quit) {
      icon = Icons.exit_to_app;
      color = Colors.red;
      headline = 'You left the exam';
    }

    final total = attempt.totalQuestions;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: color),
            const SizedBox(height: 16),
            Text(headline,
                style: textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(attempt.examTitle, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (showScore) ...[
              if (attempt.score != null) ...[
                Text('${attempt.score} / $total',
                    style: textTheme.displayMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                if (total > 0)
                  Text('${(attempt.score! * 100 / total).round()}%'),
              ] else
                const Text('The score is still being recorded.'),
            ] else
              const Text(
                'Your examiner has chosen not to show scores for this exam.',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 8),
            Text('Time taken: ${formatDuration(attempt.secondsTaken)}'),
            if (showScore && attempt.score == null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => context.read<ResultCubit>().load(),
                child: const Text('Retry loading score'),
              ),
            ],
            const SizedBox(height: 32),
            FilledButton(
              // Go back to the first screen (the exams list).
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Back to exams'),
            ),
          ],
        ),
      ),
    );
  }
}
