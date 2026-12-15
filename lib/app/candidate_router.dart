import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models/app_user.dart';
import '../core/repositories/auth_repository.dart';

import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/register_page.dart';

import '../features/categories/presentation/pages/categories_page.dart';
import '../features/exam_browsing/presentation/pages/exams_page.dart';

// Converts Firebase Auth stream events into router refresh notifications.
class AuthRefreshListenable extends ChangeNotifier {
  AuthRefreshListenable(Stream<AppUser?> authStream) {
    _subscription = authStream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<AppUser?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

// Creates the navigation configuration for the Candidate app.
GoRouter createCandidateRouter({
  required AuthRepository authRepository,
  required Listenable refreshListenable,
}) {
  return GoRouter(
    initialLocation: '/categories',
    refreshListenable: refreshListenable,

    // Protect candidate routes based on Firebase authentication state.
    redirect: (context, state) {
      final isLoggedIn = authRepository.currentUser != null;

      final isAuthPage =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!isLoggedIn && !isAuthPage) {
        return '/login';
      }

      if (isLoggedIn && isAuthPage) {
        return '/categories';
      }

      return null;
    },

    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) {
          return LoginPage(onRegisterPressed: () => context.go('/register'));
        },
      ),

      GoRoute(
        path: '/register',
        builder: (context, state) {
          return RegisterPage(onLoginPressed: () => context.go('/login'));
        },
      ),

      GoRoute(
        path: '/categories',
        builder: (context, state) {
          return CategoriesPage(
            showLogout: true,
            onCategorySelected: (category) {
              context.push(
                '/categories/${category.id}/exams',
                extra: category.name,
              );
            },
          );
        },
      ),

      GoRoute(
        path: '/categories/:categoryId/exams',
        builder: (context, state) {
          return ExamsPage(
            categoryId: state.pathParameters['categoryId'],
            categoryName: state.extra as String?,
          );
        },
      ),
    ],
  );
}
