import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/models/exam_model.dart';
import '../../../core/models/question_model.dart';
import '../../../core/models/answer_key_model.dart';
import '../../../core/repositories/exam_repository.dart';

class FirebaseExamRepository implements ExamRepository {
  FirebaseExamRepository(this.db);

  final FirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> get _exams =>
      db.collection(AppConstants.examsCollection);

  CollectionReference<Map<String, dynamic>> _questions(String id) =>
      _exams.doc(id).collection(AppConstants.questionsSubcollection);

  CollectionReference<Map<String, dynamic>> _answerKeys(String id) =>
      _exams.doc(id).collection('answerKeys');

  // Publish exam, questions and answer keys atomically.
  Future<void> publish(
    ExamModel exam,
    List<QuestionModel> questions,
    List<AnswerKeyModel> answerKeys,
  ) async {
    final ref = _exams.doc();
    final batch = db.batch();

    batch.set(ref, exam.toMap());

    for (final question in questions) {
      batch.set(_questions(ref.id).doc(question.id), question.toMap());
    }

    for (final answerKey in answerKeys) {
      batch.set(
        _answerKeys(ref.id).doc(answerKey.questionId),
        answerKey.toMap(),
      );
    }

    await batch.commit();
  }

  Stream<List<ExamModel>> _watch(Query<Map<String, dynamic>> query) {
    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => ExamModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  @override
  Stream<List<ExamModel>> getExams() => _watch(_exams);

  @override
  Stream<List<ExamModel>> getExamsByCategory(String categoryId) {
    return _watch(_exams.where('categoryId', isEqualTo: categoryId));
  }

  @override
  Future<ExamModel?> getExamById(String id) async {
    final doc = await _exams.doc(id).get();

    return doc.exists ? ExamModel.fromMap(id, doc.data()!) : null;
  }

  @override
  Future<void> createExam(ExamModel exam) {
    return _exams.doc(exam.id.isEmpty ? null : exam.id).set(exam.toMap());
  }

  @override
  Future<void> updateExam(ExamModel exam) {
    return _exams.doc(exam.id).update(exam.toMap());
  }

  @override
  Future<void> deleteExam(String id) async {
    final questions = await _questions(id).get();
    final answerKeys = await _answerKeys(id).get();

    final batch = db.batch();

    for (final question in questions.docs) {
      batch.delete(question.reference);
    }

    for (final answerKey in answerKeys.docs) {
      batch.delete(answerKey.reference);
    }

    batch.delete(_exams.doc(id));

    await batch.commit();
  }

  @override
  Future<List<QuestionModel>> getQuestions(String examId) async {
    final snapshot = await _questions(examId).get();

    return snapshot.docs
        .map((doc) => QuestionModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Examiner-only operation. Do not expose this to Candidate screens.
  Future<List<AnswerKeyModel>> getAnswerKeys(String examId) async {
    final snapshot = await _answerKeys(examId).get();

    return snapshot.docs
        .map((doc) => AnswerKeyModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<void> addQuestion(String examId, QuestionModel question) {
    return _questions(examId)
        .doc(question.id.isEmpty ? null : question.id)
        .set(question.toMap());
  }

  @override
  Future<void> updateQuestion(String examId, QuestionModel question) {
    return _questions(examId).doc(question.id).update(question.toMap());
  }

  @override
  Future<void> deleteQuestion(String examId, String questionId) {
    return _questions(examId).doc(questionId).delete();
  }
}
