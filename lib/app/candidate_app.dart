import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/repositories/auth_repository.dart';
import '../core/repositories/category_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/categories/data/firebase_category_image_service.dart';
import '../features/categories/data/firebase_category_repository.dart';
import '../features/categories/services/category_image_service.dart';
import 'candidate_router.dart';

// Main application widget for candidates.
class CandidateApp extends StatefulWidget {
  const CandidateApp({super.key});

  @override
  State<CandidateApp> createState() => _CandidateAppState();
}

class _CandidateAppState extends State<CandidateApp> {
  // Create Firebase implementations once and reuse them.
  late final AuthRepository _authRepository = FirebaseAuthRepository();

  late final CategoryRepository _categoryRepository =
      FirebaseCategoryRepository();

  late final CategoryImageService _imageService =
      FirebaseCategoryImageService();

  // Listen to Firebase authentication changes.
  late final _authRefreshListenable = AuthRefreshListenable(
    _authRepository.authStateChanges,
  );

  // Create the router and connect it to the authentication listener.
  late final _router = createCandidateRouter(
    authRepository: _authRepository,
    refreshListenable: _authRefreshListenable,
  );

  @override
  void dispose() {
    // Release router and stream listener resources.
    _router.dispose();
    _authRefreshListenable.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        // Makes Firebase Auth available to authentication screens.
        RepositoryProvider<AuthRepository>.value(value: _authRepository),

        // Makes Firestore category operations available.
        RepositoryProvider<CategoryRepository>.value(
          value: _categoryRepository,
        ),

        // Makes image picking and uploading available.
        RepositoryProvider<CategoryImageService>.value(value: _imageService),
      ],
      child: MaterialApp.router(
        title: 'Candidate App',
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
      ),
    );
  }
}
