
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'mock_exam_repository.dart';
import 'mock_category_repository.dart';

import '../core/repositories/exam_repository.dart';
import '../core/repositories/category_repository.dart';

import '../features/exam_browsing/cubit/exam_browsing_cubit.dart';
import '../features/exam_browsing/cubit/candidate_categories_cubit.dart';

import '../features/categories/presentation/pages/categories_page.dart';

class CandidateApp extends StatelessWidget {
  const CandidateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<ExamRepository>(
      create: (_) => MockExamRepository(),
      child: RepositoryProvider<CategoryRepository>(
        create: (_) => MockCategoryRepository(),
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => ExamBrowsingCubit(
                context.read<ExamRepository>(),
              ),
            ),
            BlocProvider(
              create: (context) => CandidateCategoriesCubit(
                context.read<CategoryRepository>(),
              ),
            ),
          ],
          child: MaterialApp(
            title: 'Candidate App',
            debugShowCheckedModeBanner: false,
            home: const CategoriesPage(),
          ),
        ),
      ),
    );
  }
}
