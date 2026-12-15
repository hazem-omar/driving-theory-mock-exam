import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/category_model.dart';
import '../../../../core/repositories/category_repository.dart';
import '../../../../core/state/request_status.dart';
import '../../../exams/data/firebase_exam_repository.dart';
import '../../../exams/presentation/pages/create_exam_page.dart';
import '../../cubit/category_cubit.dart';
import '../../cubit/category_state.dart';
import '../../services/category_image_service.dart';
import '../widgets/add_category_dialog.dart';
import '../widgets/category_message_view.dart';
import '../widgets/category_thumbnail.dart';

// Examiner screen to add categories, delete categories, and create exams.

class ManageCategoriesPage extends StatelessWidget {
  const ManageCategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CategoryCubit(
        categoryRepository: context.read<CategoryRepository>(),
        imageService: context.read<CategoryImageService>(),
      )..loadCategories(),
      child: const _ManageCategoriesView(),
    );
  }
}

class _ManageCategoriesView extends StatelessWidget {
  const _ManageCategoriesView();

  Future<void> _confirmDelete(
    BuildContext context,
    CategoryModel category,
  ) async {
    final cubit = context.read<CategoryCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          'Delete "${category.name}"? This also removes its image and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      cubit.deleteCategory(category);
    }
  }

  Future<void> _createExam(BuildContext context, CategoryModel category) async {
    final repository = context.read<FirebaseExamRepository>();

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            CreateExamPage(category: category, onSave: repository.publish),
      ),
    );

    if (saved == true && context.mounted) {
      _showMessage(context, 'Exam saved successfully');
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CategoryCubit, CategoryState>(
          listenWhen: (previous, current) =>
              previous.createStatus != current.createStatus &&
              current.createStatus == RequestStatus.success,
          listener: (context, state) {
            _showMessage(context, 'Category added');
          },
        ),
        BlocListener<CategoryCubit, CategoryState>(
          listenWhen: (previous, current) =>
              previous.deleteStatus != current.deleteStatus &&
              (current.deleteStatus == RequestStatus.success ||
                  current.deleteStatus == RequestStatus.error),
          listener: (context, state) {
            _showMessage(
              context,
              state.deleteStatus == RequestStatus.success
                  ? 'Category deleted'
                  : state.deleteError ?? 'Could not delete the category.',
            );
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage Categories'),
          actions: [
            IconButton(
              tooltip: 'Live monitoring',
              onPressed: () => context.go('/monitoring'),
              icon: const Icon(Icons.visibility_outlined),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showAddCategoryDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Add category'),
        ),
        body: BlocBuilder<CategoryCubit, CategoryState>(
          builder: (context, state) {
            return Column(
              children: [
                if (state.isDeleting) const LinearProgressIndicator(),
                Expanded(child: _buildBody(context, state)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, CategoryState state) {
    switch (state.status) {
      case RequestStatus.initial:
      case RequestStatus.loading:
        return const Center(child: CircularProgressIndicator());

      case RequestStatus.error:
        return CategoryMessageView(
          icon: Icons.error_outline,
          message:
              state.errorMessage ??
              'Could not load the categories. Please try again.',
          actionLabel: 'Try again',
          onAction: () => context.read<CategoryCubit>().loadCategories(),
        );

      case RequestStatus.success:
        if (state.categories.isEmpty) {
          return const CategoryMessageView(
            icon: Icons.category_outlined,
            message: 'No categories yet. Tap "Add category" to create one.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: state.categories.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final category = state.categories[index];

            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(8),
                leading: SizedBox(
                  width: 64,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CategoryThumbnail(imageUrl: category.imageUrl),
                  ),
                ),
                title: Text(
                  category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Create exam',
                      icon: const Icon(Icons.add_box_outlined),
                      onPressed: state.isDeleting
                          ? null
                          : () => _createExam(context, category),
                    ),
                    IconButton(
                      tooltip: 'Delete category',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: state.isDeleting
                          ? null
                          : () => _confirmDelete(context, category),
                    ),
                  ],
                ),
              ),
            );
          },
        );
    }
  }
}
