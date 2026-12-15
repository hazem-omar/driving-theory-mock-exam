import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../cubit/monitoring_cubit.dart';
import '../../cubit/monitoring_state.dart';
import '../../data/models/attempt.dart';
import '../../data/monitoring_repository.dart';
import '../widgets/state_message.dart';
import 'candidate_monitor_page.dart';

/// Examiner Dashboard: every candidate taking an exam right now,
/// grouped by exam. Pass examId to show only one exam.
class ExaminerDashboardPage extends StatelessWidget {
  final String? examId;
  const ExaminerDashboardPage({super.key, this.examId});

  @override
  Widget build(BuildContext context) {
    // BlocProvider creates the cubit and makes it available to every
    // widget below it. It also closes the cubit when the page is left.
    return BlocProvider(
      create: (_) => MonitoringCubit(MonitoringRepository(), examId: examId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Live monitoring')),
        // BlocBuilder = rebuild this UI every time the state changes.
        body: BlocBuilder<MonitoringCubit, MonitoringState>(
          builder: (context, state) {
            return switch (state) {
              MonitoringLoading() =>
                const Center(child: CircularProgressIndicator()),
              MonitoringError(:final message) => StateMessage(
                  icon: Icons.error_outline,
                  text: 'Could not load candidates.\n$message',
                ),
              MonitoringLoaded s => _DashboardList(attempts: s.activeAttempts),
            };
          },
        ),
      ),
    );
  }
}

class _DashboardList extends StatelessWidget {
  final List<Attempt> attempts;
  const _DashboardList({required this.attempts});

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) {
      return const StateMessage(
        icon: Icons.people_outline,
        text: 'No candidates are taking an exam right now.\n'
            'They will appear here as soon as they start.',
      );
    }

    // Group attempts by exam so each exam gets its own section.
    final byExam = <String, List<Attempt>>{};
    for (final a in attempts) {
      byExam.putIfAbsent(a.examId, () => []).add(a);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final entry in byExam.entries) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(entry.value.first.examTitle,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Text('${entry.value.length} of 2 seats taken'),
              ],
            ),
          ),
          for (final a in entry.value) _CandidateTile(attempt: a),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  final Attempt attempt;
  const _CandidateTile({required this.attempt});

  @override
  Widget build(BuildContext context) {
    final name = attempt.candidateName;
    final total =
        attempt.totalQuestions > 0 ? ' of ${attempt.totalQuestions}' : '';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
        ),
        title: Text(name),
        subtitle: Text(
          'Current question: ${attempt.currentQuestionId ?? '—'}$total, '
          '${attempt.answers.length} answered',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CandidateMonitorPage(
              examId: attempt.examId,
              examTitle: attempt.examTitle,
              initialAttemptId: attempt.id,
            ),
          ),
        ),
      ),
    );
  }
}
