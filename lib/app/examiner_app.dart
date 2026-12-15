import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/examiner_config.dart';
import '../core/repositories/auth_repository.dart';
import '../core/repositories/category_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/categories/data/firebase_category_image_service.dart';
import '../features/categories/data/firebase_category_repository.dart';
import '../features/categories/services/category_image_service.dart';
import 'examiner_router.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/repositories/exam_repository.dart';
import '../features/exams/data/firebase_exam_repository.dart';
import '../features/monitoring/services/examiner_push_notifications.dart';

// Main application widget for examiners.
class ExaminerApp extends StatefulWidget {
  const ExaminerApp({super.key});

  @override
  State<ExaminerApp> createState() => _ExaminerAppState();
}

class _ExaminerAppState extends State<ExaminerApp> {
  // Create Firebase repositories and services once.
  late final AuthRepository _authRepository = FirebaseAuthRepository();

  late final CategoryRepository _categoryRepository =
      FirebaseCategoryRepository();

  late final CategoryImageService _imageService =
      FirebaseCategoryImageService();

  // Create the Examiner navigation router.
  late final _router = createExaminerRouter();

  // Authenticate the Examiner silently before displaying the application.
  late final Future<void> _authInitialization = _initializeExaminer();
  late final FirebaseExamRepository _examRepository = FirebaseExamRepository(
    FirebaseFirestore.instance,
  );
  Future<void> _initializeExaminer() async {
    // Make sure the Examiner credentials were provided.
    if (!ExaminerConfig.isConfigured) {
      throw StateError(
        'Examiner credentials are missing. '
        'Check examiner.env.json and the Flutter run command.',
      );
    }

    // Reuse the existing Firebase session if one is available.
    if (_authRepository.currentUser == null) {
      // Sign in automatically without showing a login screen.
      await _authRepository.signIn(
        email: ExaminerConfig.email,
        password: ExaminerConfig.password,
      );
    }

    // Force refresh the ID token to load the latest custom claims.
    final user = FirebaseAuth.instance.currentUser;
    await user?.getIdToken(true);
    final claims = await user?.getIdTokenResult();
    if (claims?.claims?['role'] == 'examiner') {
      unawaited(
        ExaminerPushNotifications.instance.initialize(
          openMonitoring: () => _router.go('/monitoring'),
        ).catchError((Object _) {}),
      );
    }
  }

  @override
  void dispose() {
    // Release router resources.
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _authInitialization,
      builder: (context, snapshot) {
        // Show a loading indicator while authentication is being initialized.
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }

        // Display an error if silent authentication fails.
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not initialize Examiner authentication.\n'
                    'Please check your configuration and connection.\n\n'
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        // Display the Examiner application after successful authentication.
        return MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthRepository>.value(value: _authRepository),
            RepositoryProvider<CategoryRepository>.value(
              value: _categoryRepository,
            ),
            RepositoryProvider<ExamRepository>.value(value: _examRepository),
            RepositoryProvider<FirebaseExamRepository>.value(
              value: _examRepository,
            ),
            RepositoryProvider<CategoryImageService>.value(
              value: _imageService,
            ),
          ],
          child: MaterialApp.router(
            title: 'Examiner App',
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
          ),
        );
      },
    );
  }
}
