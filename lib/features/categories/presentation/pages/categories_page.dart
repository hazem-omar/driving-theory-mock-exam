import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../exam_browsing/cubit/candidate_categories_cubit.dart';
import '../../../exam_browsing/cubit/candidate_categories_state.dart';
import '../../../exam_browsing/presentation/pages/exams_page.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  @override
  void initState() {
    super.initState();
    context.read<CandidateCategoriesCubit>().loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('License Categories')),
      body: BlocBuilder<CandidateCategoriesCubit, CandidateCategoriesState>(
        builder: (context, state) {
          if (state.status == CandidateCategoriesStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == CandidateCategoriesStatus.failure) {
            return Center(
              child: Text(state.errorMessage ?? 'Failed to load categories'),
            );
          }

          if (state.categories.isEmpty) {
            return const Center(child: Text('No categories available'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: state.categories.length,
            itemBuilder: (context, index) {
              final category = state.categories[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(Icons.directions_car),
                  title: Text(category.name),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ExamsPage(
                          categoryId: category.id,
                          categoryName: category.name,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
