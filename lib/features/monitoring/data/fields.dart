/// Every Firestore name my part reads, in one place.
/// If a teammate uses a different name, change it HERE only.
class Fields {
  // Collections
  static const exams = 'exams';
  static const attempts = 'attempts';
  static const questionsSub = 'questions'; // only if questions are a subcollection

  // Attempt fields (written by Members 3 & 4)
  static const examId = 'examId';
  static const examTitle = 'examTitle';
  static const candidateId = 'candidateId';
  static const candidateName = 'candidateName';
  static const status = 'status';
  static const currentQuestionIndex = 'currentQuestionIndex';
  static const answers = 'answers'; // map: {"0": true, "3": false}
  static const score = 'score';
  static const totalQuestions = 'totalQuestions';
  static const startedAt = 'startedAt';
  static const finishedAt = 'finishedAt';
  static const timeTakenSeconds = 'timeTakenSeconds';

  // Attempt status values
  static const active = 'active';
  static const finished = 'finished';
  static const quit = 'quit';
  static const timeout = 'timeout';
  static const doneStatuses = [finished, quit, timeout];

  // Exam fields (written by Member 2)
  static const showFinalScore = 'showFinalScore';
  static const questions = 'questions';
  static const questionText = 'text';
  static const correctAnswer = 'correctAnswer';
}
