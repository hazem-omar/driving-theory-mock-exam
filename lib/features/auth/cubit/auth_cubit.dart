import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/models/app_user.dart';
import '../../../core/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required AuthRepository authRepository})
    : _authRepository = authRepository,
      super(const AuthState());

  static const String _genericError = 'Something went wrong. Please try again.';

  final AuthRepository _authRepository;

  // Register a new candidate
  Future<void> register({required String email, required String password}) {
    return _authenticate(
      () => _authRepository.register(email: email.trim(), password: password),
    );
  }

  // Login an existing candidate
  Future<void> signIn({required String email, required String password}) {
    return _authenticate(
      () => _authRepository.signIn(email: email.trim(), password: password),
    );
  }

  // Logout the current candidate
  Future<void> signOut() async {
    if (state.isLoading) return;

    emit(const AuthState.loading());

    try {
      await _authRepository.signOut();
      if (isClosed) return;
      emit(const AuthState.success());
    } on AppException catch (e) {
      if (isClosed) return;
      emit(AuthState.failure(e.message));
    } catch (_) {
      if (isClosed) return;
      emit(const AuthState.failure(_genericError));
    }
  }

  Future<void> _authenticate(Future<AppUser> Function() request) async {
    if (state.isLoading) return;

    emit(const AuthState.loading());

    try {
      final user = await request();
      if (isClosed) return;
      emit(AuthState.success(user: user));
    } on AppException catch (e) {
      if (isClosed) return;
      emit(AuthState.failure(e.message));
    } catch (_) {
      if (isClosed) return;
      emit(const AuthState.failure(_genericError));
    }
  }
}
