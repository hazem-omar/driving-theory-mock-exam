class AppConstants {
  AppConstants._();

  // Firestore Collections
  static const String categoriesCollection = 'categories';
  static const String examsCollection = 'exams';
  static const String examAttemptsCollection = 'examAttempts';
  static const String examResultsCollection = 'examResults';

  // Firestore Subcollections
  static const String questionsSubcollection = 'questions';

  // Exam Attempt Statuses
  static const String attemptInProgress = 'inProgress';
  static const String attemptSubmitted = 'submitted';
  static const String attemptTimedOut = 'timedOut';
  static const String attemptQuit = 'quit';
}
