import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/category_model.dart';
import '../../../../core/repositories/category_repository.dart';
import '../../../../core/state/request_status.dart';
import '../../../auth/presentation/widgets/logout_button.dart';
import '../../cubit/category_cubit.dart';
import '../../cubit/category_state.dart';
import '../../services/category_image_service.dart';
import '../widgets/category_message_view.dart';
import '../widgets/category_thumbnail.dart';

// Candidate screen listing the license categories.

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({
    super.key,
    required this.onCategorySelected,
    this.showLogout = true,
  });

  final ValueChanged<CategoryModel> onCategorySelected;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CategoryCubit(
        categoryRepository: context.read<CategoryRepository>(),
        imageService: context.read<CategoryImageService>(),
      )..loadCategories(),
      child: _CategoriesView(
        onCategorySelected: onCategorySelected,
        showLogout: showLogout,
      ),
    );
  }
}

class _CategoriesView extends StatelessWidget {
  const _CategoriesView({
    required this.onCategorySelected,
    required this.showLogout,
  });

  final ValueChanged<CategoryModel> onCategorySelected;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('License Categories'),
        actions: [if (showLogout) const LogoutButton()],
      ),
      body: BlocBuilder<CategoryCubit, CategoryState>(
        builder: (context, state) {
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
                  message: 'No license categories are available yet.',
                );
              }

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.9,
                ),
                itemCount: state.categories.length,
                itemBuilder: (context, index) {
                  final category = state.categories[index];

                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onCategorySelected(category),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: CategoryThumbnail(
                              imageUrl: category.imageUrl,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              category.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
          }
        },
      ),
    );
  }
}
