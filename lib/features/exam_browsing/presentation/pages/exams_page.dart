import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'exam_details_page.dart';

import '../../cubit/exam_browsing_cubit.dart';
import '../../cubit/exam_browsing_state.dart';

class ExamsPage extends StatefulWidget {
  final String? categoryId;
  final String? categoryName;

  const ExamsPage({super.key, this.categoryId, this.categoryName});

  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  @override
  void initState() {
    super.initState();
    if (widget.categoryId == null) {
      context.read<ExamBrowsingCubit>().loadExams();
    } else {
      context.read<ExamBrowsingCubit>().loadExamsByCategory(widget.categoryId!);
    }
  }

  Future<void> _selectExamDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (selectedDate != null && mounted) {
      context.read<ExamBrowsingCubit>().searchExamsByDate(selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Available Exams')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ElevatedButton.icon(
                  onPressed: _selectExamDate,
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Search by Date'),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () {
                    context.read<ExamBrowsingCubit>().clearDateSearch();
                  },
                  child: const Text('Clear Search'),
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<ExamBrowsingCubit, ExamBrowsingState>(
              builder: (context, state) {
                if (state.status == ExamBrowsingStatus.loading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.status == ExamBrowsingStatus.failure) {
                  return Center(
                    child: Text(state.errorMessage ?? 'Something went wrong'),
                  );
                }

                if (state.exams.isEmpty) {
                  return const Center(child: Text('No exams available'));
                }

                return ListView.builder(
                  itemCount: state.exams.length,
                  itemBuilder: (context, index) {
                    final exam = state.exams[index];

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: ListTile(
                        title: Text(exam.title),
                        subtitle: Text(
                          'Date: ${exam.date.toLocal().toString().split(' ')[0]}\n'
                          'Duration: ${exam.duration} minutes',
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ExamDetailsPage(exam: exam),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
