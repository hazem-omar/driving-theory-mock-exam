class ExaminerConfig {
  static const String email = String.fromEnvironment('EXAMINER_EMAIL');

  static const String password = String.fromEnvironment('EXAMINER_PASSWORD');

  static bool get isConfigured => email.isNotEmpty && password.isNotEmpty;
}
