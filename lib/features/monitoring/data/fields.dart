/// Firestore names and statuses used by the Member 4 schema.
class Fields {
  static const exams = 'exams';
  static const attempts = 'examAttempts';
  static const results = 'examResults';
  static const questionsSub = 'questions';
  static const answerKeysSub = 'answerKeys';

  static const examId = 'examId';
  static const candidateId = 'candidateId';
  static const status = 'status';
  static const answers = 'answers';
  static const currentQuestionId = 'currentQuestionId';
  static const score = 'score';
  static const startedAt = 'startedAt';
  static const endedAt = 'endedAt';
  static const elapsedSeconds = 'elapsedSeconds';
  static const completedAt = 'completedAt';

  static const inProgress = 'inProgress';
  static const submitted = 'submitted';
  static const timedOut = 'timedOut';
  static const quit = 'quit';
  static const doneStatuses = [submitted, timedOut, quit];

  static const title = 'title';
  static const showFinalScore = 'showFinalScore';
  static const questionText = 'text';
}
