import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubit/monitoring_cubit.dart';
import '../../cubit/monitoring_state.dart';
import '../../data/models/attempt.dart';
import '../../data/models/question.dart';
import '../../data/monitoring_repository.dart';
import '../../utils/format.dart';
import '../widgets/state_message.dart';

/// Real-time view of one exam. Chips at the top switch between the
/// active candidates; the list shows each question and their answer.
class CandidateMonitorPage extends StatelessWidget {
  final String examId;
  final String examTitle;
  final String? initialAttemptId;

  const CandidateMonitorPage({
    super.key,
    required this.examId,
    required this.examTitle,
    this.initialAttemptId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MonitoringCubit(
        MonitoringRepository(),
        examId: examId,
        initialAttemptId: initialAttemptId,
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(examTitle)),
        body: BlocBuilder<MonitoringCubit, MonitoringState>(
          builder: (context, state) {
            return switch (state) {
              MonitoringLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              MonitoringError(:final message) => StateMessage(
                icon: Icons.error_outline,
                text: 'Something went wrong.\n$message',
              ),
              MonitoringLoaded s => _MonitorBody(state: s),
            };
          },
        ),
      ),
    );
  }
}

class _MonitorBody extends StatelessWidget {
  final MonitoringLoaded state;
  const _MonitorBody({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.selectedId == null) {
      return const StateMessage(
        icon: Icons.people_outline,
        text: 'No candidates are taking this exam right now.',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              children: [
                for (final a in state.activeAttempts)
                  ChoiceChip(
                    label: Text(a.candidateName),
                    selected: a.id == state.selectedId,
                    // context.read = get the cubit and CALL a method on it.
                    onSelected: (_) =>
                        context.read<MonitoringCubit>().selectCandidate(a.id),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: _CandidateDetail(state: state)),
      ],
    );
  }
}

class _CandidateDetail extends StatelessWidget {
  final MonitoringLoaded state;
  const _CandidateDetail({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.selectedLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final attempt = state.selectedAttempt;
    if (attempt == null) {
      return const StateMessage(
        icon: Icons.search_off,
        text: 'This attempt no longer exists.',
      );
    }

    final questions = state.questions;
    final total = questions.isNotEmpty
        ? questions.length
        : attempt.totalQuestions;
    final currentQuestionIndex = questions.indexWhere(
      (question) => question.id == attempt.currentQuestionId,
    );
    final currentQuestionNumber = currentQuestionIndex >= 0
        ? '${currentQuestionIndex + 1}'
        : attempt.currentQuestionId ?? '—';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SummaryCard(
          attempt: attempt,
          total: total,
          currentQuestionNumber: currentQuestionNumber,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < total; i++)
          _AnswerRow(
            index: i,
            question: i < questions.length ? questions[i] : null,
            answer: i < questions.length
                ? attempt.answers[questions[i].id]
                : null,
            isCurrent: attempt.isActive && i == currentQuestionIndex,
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final Attempt attempt;
  final int total;
  final String currentQuestionNumber;
  const _SummaryCard({
    required this.attempt,
    required this.total,
    required this.currentQuestionNumber,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(attempt.candidateName, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Candidate ${statusLabel(attempt.status)}'),
            const SizedBox(height: 8),
            if (attempt.isActive)
              Text(
                attempt.currentQuestionId == null
                    ? 'Current question not selected'
                    : 'Now on question $currentQuestionNumber of $total',
              ),
            Text('Answered ${attempt.answers.length} of $total'),
            if (attempt.isDone) ...[
              if (attempt.score != null)
                Text('Final score: ${attempt.score} / $total'),
              Text('Time taken: ${formatDuration(attempt.secondsTaken)}'),
            ],
          ],
        ),
      ),
    );
  }

}

class _AnswerRow extends StatelessWidget {
  final int index;
  final Question? question;
  final bool? answer;
  final bool isCurrent;

  const _AnswerRow({
    required this.index,
    required this.question,
    required this.answer,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final given = answer; // local copy so Dart can check it for null
    final answerText = given == null
        ? 'Not answered'
        : (given ? 'True' : 'False');

    return Card(
      // Highlight the question the candidate is looking at right now.
      color: isCurrent ? Theme.of(context).colorScheme.primaryContainer : null,
      child: ListTile(
        leading: CircleAvatar(child: Text('${index + 1}')),
        title: Text(question?.text ?? 'Question ${index + 1}'),
        subtitle: isCurrent
            ? const Text('Candidate is on this question')
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              answerText,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
