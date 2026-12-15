// ignore_for_file: use_build_context_synchronously

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubit/exam_taking_cubit.dart';
import '../../cubit/exam_taking_state.dart';
import '../../../../core/repositories/auth_repository.dart';
import '../../../attempts/cubit/attempt_cubit.dart';
import '../../../attempts/cubit/attempt_state.dart';
import '../../../monitoring/presentation/pages/result_page.dart';

class TakeExamPage extends StatefulWidget {
  final String examId;
  final int duration;
  const TakeExamPage({super.key, required this.examId, required this.duration});
  @override
  State<TakeExamPage> createState() => _TakeExamPageState();
}

class _TakeExamPageState extends State<TakeExamPage> {
  final bool _allowPop = false;
  bool _initialized = false;
  bool _resultPushed = false;

@override
  void initState() {
    super.initState();

    debugPrint('🔥 TAKE EXAM PAGE INIT');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('🔥 POST FRAME CALLBACK');
      _initializeExam();
    });
  }

Future<void> _initializeExam() async {
    if (_initialized) return;
    _initialized = true;

    final takingCubit = context.read<ExamTakingCubit>();
    final attemptCubit = context.read<AttemptCubit>();

    debugPrint('STEP 1: Loading questions');

    await takingCubit.loadQuestions(widget.examId);
    if (!mounted) return;

    debugPrint('Questions status: ${takingCubit.state.status}');
    debugPrint('Questions error: ${takingCubit.state.errorMessage}');

    final questionsState = takingCubit.state;

    if (questionsState.status != ExamTakingStatus.success ||
        questionsState.questions.isEmpty) {
      return;
    }

    final candidate = context.read<AuthRepository>().currentUser;
    if (candidate == null) {
      debugPrint('Candidate is null');
      return;
    }

    debugPrint('STEP 2: Starting attempt');
    debugPrint('Candidate UID: ${candidate.id}');
    debugPrint('Exam ID: ${widget.examId}');

    await attemptCubit.startAttempt(
      examId: widget.examId,
      candidateId: candidate.id,
      durationMinutes: widget.duration,
    );

    if (!mounted) return;

    final attempt = attemptCubit.state.attempt;
    if (attemptCubit.state.status == AttemptStatus.inProgress && attempt != null) {
      takingCubit.restoreAttemptProgress(answers: attempt.answers, currentQuestionId: attempt.currentQuestionId);
    }

    debugPrint('Attempt status: ${attemptCubit.state.status}');
    debugPrint('Attempt error: ${attemptCubit.state.errorMessage}');
  }
  void _goToQuestion(int index) {
    final takingCubit = context.read<ExamTakingCubit>();
    if (index < 0 || index >= takingCubit.state.questions.length) return;
    takingCubit.goToQuestion(index);
    context.read<AttemptCubit>().updateCurrentQuestion(
      takingCubit.state.questions[index].id,
    );
  }

  Future<void> _quitAndLeave() async {
    final attemptCubit = context.read<AttemptCubit>();
    await attemptCubit.quitAttempt();
    if (!mounted) return;
    if (attemptCubit.state.status == AttemptStatus.completed) {
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            attemptCubit.state.errorMessage ?? 'Could not quit the exam.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmSubmit() async {
    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit Exam?'),
        content: const Text('Are you sure you want to submit your exam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (shouldSubmit != true || !mounted) return;

    final attemptCubit = context.read<AttemptCubit>();
    await attemptCubit.submitAttempt();
    if (!mounted) return;

    if (attemptCubit.state.status == AttemptStatus.completed) {
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            attemptCubit.state.errorMessage ?? 'Could not submit the exam.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AttemptCubit, AttemptState>(
      listenWhen: (previous, current) =>
          previous.status != AttemptStatus.completed &&
          current.status == AttemptStatus.completed,
      listener: (context, state) {
        final attempt = state.attempt;
        if (_resultPushed || attempt == null) return;
        _resultPushed = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ResultPage(
              attemptId: attempt.id,
              examId: widget.examId,
            ),
          ),
        );
      },
      child: PopScope(
      canPop:
          _allowPop ||
          context.watch<AttemptCubit>().state.status == AttemptStatus.completed,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldLeave = await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Leave Exam?'),
              content: const Text(
                'Are you sure you want to leave this exam? '
                'Your progress may be lost.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Stay'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Leave'),
                ),
              ],
            );
          },
        );

        if (shouldLeave == true && mounted) {
          await _quitAndLeave();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Driving Theory Exam')),
        body: BlocBuilder<ExamTakingCubit, ExamTakingState>(
          builder: (context, state) {
            final attemptState = context.watch<AttemptCubit>().state;

            if (state.status == ExamTakingStatus.loading ||
                state.status == ExamTakingStatus.initial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == ExamTakingStatus.failure) {
              return Center(
                child: Text(state.errorMessage ?? 'Failed to load questions'),
              );
            }

            if (state.questions.isEmpty) {
              return const Center(child: Text('No questions available'));
            }

            if (attemptState.status == AttemptStatus.loading ||
                attemptState.status == AttemptStatus.initial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (attemptState.status == AttemptStatus.failure) {
              return Center(
                child: Text(
                  attemptState.errorMessage ?? 'Could not start this attempt.',
                  textAlign: TextAlign.center,
                ),
              );
            }

            if (attemptState.status == AttemptStatus.submitting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (attemptState.status == AttemptStatus.completed) {
              return const Center(child: CircularProgressIndicator());
            }

            final currentQuestion = state.questions[state.currentQuestionIndex];

            final selectedAnswer = state.answers[currentQuestion.id];

            final answeredCount = state.answers.length;
            final unansweredCount = state.questions.length - answeredCount;

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          'Time Remaining: ${attemptState.remainingSeconds ~/ 60}:${(attemptState.remainingSeconds % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Question ${state.currentQuestionIndex + 1} '
                      'of ${state.questions.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 30),
                    LinearProgressIndicator(
                      value:
                          (state.currentQuestionIndex + 1) /
                          state.questions.length,
                    ),

                    const SizedBox(height: 30),

                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(state.questions.length, (index) {
                        final isCurrentQuestion =
                            state.currentQuestionIndex == index;

                        final isAnswered = state.answers.containsKey(
                          state.questions[index].id,
                        );

                        return GestureDetector(
                          onTap: () => _goToQuestion(index),
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: isCurrentQuestion
                                ? Colors.blue
                                : isAnswered
                                ? Colors.green
                                : Colors.grey,
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 20),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Answered',
                                  style: TextStyle(color: Colors.green),
                                ),
                                Text(
                                  '$answeredCount',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  'Unanswered',
                                  style: TextStyle(color: Colors.red),
                                ),
                                Text(
                                  '$unansweredCount',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              children: [
                                Text('Total'),
                                Text(
                                  '${state.questions.length}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          currentQuestion.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedAnswer == true
                            ? Colors.green
                            : null,
                        foregroundColor: selectedAnswer == true
                            ? Colors.white
                            : null,
                      ),
                      onPressed: () {
                        context.read<ExamTakingCubit>().selectAnswer(true);
                        context.read<AttemptCubit>().saveAnswer(
                          questionId: currentQuestion.id,
                          answer: true,
                        );
                      },
                      child: const Text('TRUE'),
                    ),

                    const SizedBox(height: 12),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedAnswer == false
                            ? Colors.red
                            : null,
                        foregroundColor: selectedAnswer == false
                            ? Colors.white
                            : null,
                      ),
                      onPressed: () {
                        context.read<ExamTakingCubit>().selectAnswer(false);
                        context.read<AttemptCubit>().saveAnswer(
                          questionId: currentQuestion.id,
                          answer: false,
                        );
                      },
                      child: const Text('FALSE'),
                    ),

                    Container(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: state.currentQuestionIndex > 0
                                ? () => _goToQuestion(
                                    state.currentQuestionIndex - 1,
                                  )
                                : null,
                            child: const Text('Previous'),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: ElevatedButton(
                            onPressed:
                                state.currentQuestionIndex <
                                    state.questions.length - 1
                                ? () => _goToQuestion(
                                    state.currentQuestionIndex + 1,
                                  )
                                : null,
                            child: const Text('Next'),
                          ),
                        ),
                      ],
                    ),

                    Container(height: 15),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: _confirmSubmit,
                      child: const Text('SUBMIT EXAM'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      ),
    );
  }
}
