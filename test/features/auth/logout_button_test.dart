import 'dart:async';

import 'package:flutter_application_1/core/errors/app_exception.dart';
import 'package:flutter_application_1/core/models/app_user.dart';
import 'package:flutter_application_1/core/repositories/auth_repository.dart';
import 'package:flutter_application_1/features/auth/presentation/widgets/logout_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeAuthRepository implements AuthRepository {
  Future<void> Function() onSignOut = () async {};
  int signOutCalls = 0;

  @override
  Future<void> signOut() {
    signOutCalls++;
    return onSignOut();
  }

  @override
  Future<AppUser> register({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Stream<AppUser?> get authStateChanges => const Stream.empty();

  @override
  AppUser? get currentUser => null;
}

Widget buildSubject(AuthRepository repository) {
  return MaterialApp(
    home: RepositoryProvider<AuthRepository>.value(
      value: repository,
      child: Scaffold(appBar: AppBar(actions: const [LogoutButton()])),
    ),
  );
}

void main() {
  late FakeAuthRepository repository;

  setUp(() {
    repository = FakeAuthRepository();
  });

  group('LogoutButton', () {
    testWidgets('calls signOut on the repository when tapped', (tester) async {
      await tester.pumpWidget(buildSubject(repository));

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pump();

      expect(repository.signOutCalls, 1);
    });

    testWidgets('shows a progress indicator while logging out', (
      tester,
    ) async {
      final completer = Completer<void>();
      repository.onSignOut = () => completer.future;
      await tester.pumpWidget(buildSubject(repository));

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.logout), findsNothing);

      completer.complete();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.logout), findsOneWidget);
      expect(repository.signOutCalls, 1);
    });

    testWidgets('shows the error message when logging out fails', (
      tester,
    ) async {
      repository.onSignOut = () async =>
          throw const AppException(message: 'Could not log out.');
      await tester.pumpWidget(buildSubject(repository));

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Could not log out.'), findsOneWidget);
      // The button is available again so the candidate can retry
      expect(find.byIcon(Icons.logout), findsOneWidget);
    });
  });
}
