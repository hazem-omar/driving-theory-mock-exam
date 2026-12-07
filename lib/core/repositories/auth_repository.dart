import '../models/app_user.dart';

abstract class AuthRepository {
  // Register a new candidate
  Future<AppUser> register({required String email, required String password});

  // Login an existing candidate
  Future<AppUser> signIn({required String email, required String password});

  // Logout the current candidate
  Future<void> signOut();

  // Listen to authentication changes
  Stream<AppUser?> get authStateChanges;

  // Get the currently logged-in candidate
  AppUser? get currentUser;
}
