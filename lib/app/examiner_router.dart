import 'package:go_router/go_router.dart';

import '../features/categories/presentation/pages/manage_categories_page.dart';
import '../features/monitoring/presentation/pages/examiner_dashboard_page.dart';
import '../features/monitoring/presentation/widgets/completion_notifier.dart';

// Navigation configuration for the Examiner app.
GoRouter createExaminerRouter() {
  return GoRouter(
    // Examiner opens directly on category management.
    initialLocation: '/categories',

    routes: [
      GoRoute(
        path: '/categories',
        builder: (context, state) {
          return const CompletionNotifier(child: ManageCategoriesPage());
        },
      ),
      GoRoute(
        path: '/monitoring',
        builder: (context, state) {
          return const CompletionNotifier(child: ExaminerDashboardPage());
        },
      ),
    ],
  );
}
