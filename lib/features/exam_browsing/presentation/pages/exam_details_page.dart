import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/exam_model.dart';
import '../../../../core/repositories/category_repository.dart';
import '../../../../core/repositories/attempt_repository.dart';
import '../../../attempts/cubit/attempt_cubit.dart';
import '../../../attempts/services/exam_timer_service.dart';
import 'take_exam_page.dart';

// Displays the selected exam details before starting the exam.
class ExamDetailsPage extends StatelessWidget {
  final ExamModel exam;

  const ExamDetailsPage({super.key, required this.exam});

  @override
  Widget build(BuildContext context) {
    final categoryRepository = context.read<CategoryRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Exam Details')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              exam.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            Text('Exam Date: ${exam.date.toLocal().toString().split(' ')[0]}'),

            const SizedBox(height: 12),

            Text('Duration: ${exam.duration} minutes'),

            const SizedBox(height: 12),

            FutureBuilder(
              future: categoryRepository.getCategoryById(exam.categoryId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Text('Category: Loading...');
                }

                if (snapshot.hasError || snapshot.data == null) {
                  return const Text('Category: Not available');
                }

                return Text('Category: ${snapshot.data!.name}');
              },
            ),

            const SizedBox(height: 12),

            Text('Show Final Score: ${exam.showFinalScore ? "Yes" : "No"}'),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BlocProvider<AttemptCubit>(
                        create: (context) => AttemptCubit(
                          repository: context.read<AttemptRepository>(),
                          timerService: ExamTimerService(),
                        ),
                        child: TakeExamPage(
                          examId: exam.id,
                          duration: exam.duration,
                          showFinalScore: exam.showFinalScore,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Start Exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
