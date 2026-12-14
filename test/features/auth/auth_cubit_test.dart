import 'dart:async';

import 'package:flutter_application_1/core/errors/app_exception.dart';
import 'package:flutter_application_1/core/models/app_user.dart';
import 'package:flutter_application_1/core/repositories/auth_repository.dart';
import 'package:flutter_application_1/core/state/request_status.dart';
import 'package:flutter_application_1/features/auth/cubit/auth_cubit.dart';
import 'package:flutter_application_1/features/auth/cubit/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  Future<AppUser> Function()? onRegister;
  Future<AppUser> Function()? onSignIn;
  Future<void> Function()? onSignOut;

  String? lastEmail;
  String? lastPassword;
  int registerCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  Future<AppUser> register({required String email, required String password}) {
    registerCalls++;
    lastEmail = email;
    lastPassword = password;
    return onRegister!();
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    signInCalls++;
    lastEmail = email;
    lastPassword = password;
    return onSignIn!();
  }

  @override
  Future<void> signOut() {
    signOutCalls++;
    return onSignOut!();
  }

  @override
  Stream<AppUser?> get authStateChanges => const Stream.empty();

  @override
  AppUser? get currentUser => null;
}

// Runs [action] and returns every state the cubit emitted meanwhile
Future<List<AuthState>> record(
  AuthCubit cubit,
  Future<void> Function() action,
) async {
  final states = <AuthState>[];
  final subscription = cubit.stream.listen(states.add);
  await action();
  await Future<void>.delayed(Duration.zero);
  await subscription.cancel();
  return states;
}

void main() {
  const user = AppUser(id: 'uid-1', email: 'candidate@example.com');

  late FakeAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    repository = FakeAuthRepository();
    cubit = AuthCubit(authRepository: repository);
  });

  group('AuthCubit', () {
    test('starts in the initial state', () {
      expect(cubit.state.status, RequestStatus.initial);
      expect(cubit.state.user, isNull);
      expect(cubit.state.errorMessage, isNull);
    });

    test('signIn emits loading then success and trims the email', () async {
      repository.onSignIn = () async => user;

      final states = await record(
        cubit,
        () => cubit.signIn(
          email: '  candidate@example.com ',
          password: 'secret1',
        ),
      );

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(states.last.user, user);
      expect(repository.lastEmail, 'candidate@example.com');
      expect(repository.lastPassword, 'secret1');
    });

    test('signIn emits the AppException message on failure', () async {
      repository.onSignIn = () async =>
          throw const AppException(message: 'Incorrect email or password.');

      final states = await record(
        cubit,
        () => cubit.signIn(email: 'a@b.co', password: 'secret1'),
      );

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.error,
      ]);
      expect(states.last.errorMessage, 'Incorrect email or password.');
      expect(states.last.user, isNull);
    });

    test('signIn emits a generic message on unexpected errors', () async {
      repository.onSignIn = () async => throw StateError('boom');

      final states = await record(
        cubit,
        () => cubit.signIn(email: 'a@b.co', password: 'secret1'),
      );

      expect(states.last.status, RequestStatus.error);
      expect(
        states.last.errorMessage,
        'Something went wrong. Please try again.',
      );
    });

    test('register emits loading then success', () async {
      repository.onRegister = () async => user;

      final states = await record(
        cubit,
        () => cubit.register(email: ' new@example.com', password: 'secret1'),
      );

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(states.last.user, user);
      expect(repository.lastEmail, 'new@example.com');
    });

    test('register emits the AppException message on failure', () async {
      repository.onRegister = () async => throw const AppException(
        message: 'An account already exists for this email.',
      );

      final states = await record(
        cubit,
        () => cubit.register(email: 'a@b.co', password: 'secret1'),
      );

      expect(states.last.status, RequestStatus.error);
      expect(
        states.last.errorMessage,
        'An account already exists for this email.',
      );
    });

    test('ignores a second submission while one is running', () async {
      final completer = Completer<AppUser>();
      repository.onSignIn = () => completer.future;

      final first = cubit.signIn(email: 'a@b.co', password: 'secret1');
      final second = cubit.signIn(email: 'a@b.co', password: 'secret1');
      completer.complete(user);
      await Future.wait([first, second]);

      expect(repository.signInCalls, 1);
    });

    test('does not emit after the cubit is closed', () async {
      final completer = Completer<AppUser>();
      repository.onSignIn = () => completer.future;

      final request = cubit.signIn(email: 'a@b.co', password: 'secret1');
      await cubit.close();
      completer.complete(user);

      // Would throw a StateError if the cubit tried to emit after close
      await request;
      expect(cubit.isClosed, isTrue);
    });

    test('signOut emits loading then success', () async {
      repository.onSignOut = () async {};

      final states = await record(cubit, cubit.signOut);

      expect(states.map((s) => s.status).toList(), [
        RequestStatus.loading,
        RequestStatus.success,
      ]);
      expect(states.last.user, isNull);
      expect(repository.signOutCalls, 1);
    });

    test('signOut emits an error message on failure', () async {
      repository.onSignOut = () async =>
          throw const AppException(message: 'Could not log out.');

      final states = await record(cubit, cubit.signOut);

      expect(states.last.status, RequestStatus.error);
      expect(states.last.errorMessage, 'Could not log out.');
    });
  });
}
