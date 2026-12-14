import 'package:flutter/foundation.dart';

import '../core/models/exam_model.dart';
import '../core/models/question_model.dart';
import '../core/repositories/exam_repository.dart';

class MockExamRepository implements ExamRepository {
  final List<ExamModel> _exams = [
    ExamModel(
      id: 'exam1',
      categoryId: 'category1',
      title: 'Driving Theory - Basic',
      date: DateTime.now().add(const Duration(days: 2)),
      duration: 30,
      showFinalScore: true,
    ),
    ExamModel(
      id: 'exam2',
      categoryId: 'category2',
      title: 'Road Signs Test',
      date: DateTime.now().add(const Duration(days: 5)),
      duration: 20,
      showFinalScore: false,
    ),
  ];

  @override
  Stream<List<ExamModel>> getExams() {
    return Stream.value(_exams);
  }

  @override
  Stream<List<ExamModel>> getExamsByCategory(String categoryId) {
    return Stream.value(
      _exams.where((exam) => exam.categoryId == categoryId).toList(),
    );
  }

  @override
  Future<ExamModel?> getExamById(String id) async {
    for (final exam in _exams) {
      if (exam.id == id) return exam;
    }
    return null;
  }

  @override
  Future<void> createExam(ExamModel exam) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> updateExam(ExamModel exam) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> deleteExam(String id) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<List<QuestionModel>> getQuestions(String examId) async {
    return [
      const QuestionModel(
        id: 'q1',
        text: 'You must stop at a red traffic light.',
        correctAnswer: true,
      ),
      const QuestionModel(
        id: 'q2',
        text: 'You can use your phone while driving.',
        correctAnswer: false,
      ),
      const QuestionModel(
        id: 'q3',
        text: 'A seat belt is important for driver safety.',
        correctAnswer: true,
      ),
    ];
  }

  @override
  Future<void> addQuestion(String examId, QuestionModel question) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> updateQuestion(String examId, QuestionModel question) async {
    throw UnimplementedError('Mock only');
  }

  @override
  Future<void> deleteQuestion(String examId, String questionId) async {
    throw UnimplementedError('Mock only');
  }
}
