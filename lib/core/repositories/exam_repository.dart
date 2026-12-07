import '../models/exam_model.dart';
import '../models/question_model.dart';

abstract class ExamRepository {
  // Get all exams
  Stream<List<ExamModel>> getExams();

  // Get exams by category
  Stream<List<ExamModel>> getExamsByCategory(String categoryId);

  // Get one exam by ID
  Future<ExamModel?> getExamById(String id);

  // Create a new exam
  Future<void> createExam(ExamModel exam);

  // Update an existing exam
  Future<void> updateExam(ExamModel exam);

  // Delete an exam
  Future<void> deleteExam(String id);

  // Get questions belonging to an exam
  Future<List<QuestionModel>> getQuestions(String examId);

  // Add a question to an exam
  Future<void> addQuestion(String examId, QuestionModel question);

  // Update a question
  Future<void> updateQuestion(String examId, QuestionModel question);

  // Delete a question
  Future<void> deleteQuestion(String examId, String questionId);
}
