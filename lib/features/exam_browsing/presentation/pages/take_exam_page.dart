import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubit/exam_taking_cubit.dart';
import '../../cubit/exam_taking_state.dart';

class TakeExamPage extends StatefulWidget {
  final String examId;
  final int duration;
  const TakeExamPage({super.key, required this.examId, required this.duration});
  @override
  State<TakeExamPage> createState() => _TakeExamPageState();
}

class _TakeExamPageState extends State<TakeExamPage> {
  bool _allowPop = false;
  @override
  void initState() {
    super.initState();

    context.read<ExamTakingCubit>().loadQuestions(widget.examId);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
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
          setState(() {
            _allowPop = true;
          });

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.of(context).pop();
            }
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Driving Theory Exam')),
        body: BlocBuilder<ExamTakingCubit, ExamTakingState>(
          builder: (context, state) {
            if (state.status == ExamTakingStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == ExamTakingStatus.failure) {
              return Center(
                child: Text(state.errorMessage ?? 'Failed to load questions'),
              );
            }

            if (state.status == ExamTakingStatus.success &&
                state.questions.isEmpty) {
              return const Center(child: Text('No questions available'));
            }

            if (state.questions.isEmpty) {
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
                          'Time Remaining: ${widget.duration}:00',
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
                          onTap: () {
                            context.read<ExamTakingCubit>().goToQuestion(index);
                          },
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
                      },
                      child: const Text('FALSE'),
                    ),

                    Container(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: state.currentQuestionIndex > 0
                                ? () {
                                    context
                                        .read<ExamTakingCubit>()
                                        .previousQuestion();
                                  }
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
                                ? () {
                                    context
                                        .read<ExamTakingCubit>()
                                        .nextQuestion();
                                  }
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
                      onPressed: () async {
                        final shouldSubmit = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) {
                            return AlertDialog(
                              title: const Text('Submit Exam?'),
                              content: const Text(
                                'Are you sure you want to submit your exam?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext, false);
                                  },
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext, true);
                                  },
                                  child: const Text('Submit'),
                                ),
                              ],
                            );
                          },
                        );

                        if (shouldSubmit == true && mounted) {
                          // Attempt submission will be connected later.
                        }
                      },
                      child: const Text('SUBMIT EXAM'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
