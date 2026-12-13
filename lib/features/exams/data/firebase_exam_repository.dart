import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/exam_model.dart';
import '../../../core/models/question_model.dart';
import '../../../core/repositories/exam_repository.dart';

class FirebaseExamRepository implements ExamRepository {
  FirebaseExamRepository(this.db);
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> get _exams =>
      db.collection(AppConstants.examsCollection);
  CollectionReference<Map<String, dynamic>> _questions(String id) =>
      _exams.doc(id).collection(AppConstants.questionsSubcollection);

  // Keep the shared interface intact while publishing the draft atomically.
  Future<void> publish(ExamModel exam, List<QuestionModel> questions) async {
    final ref = _exams.doc();
    final batch = db.batch()..set(ref, exam.toMap());
    for (final q in questions) {
      batch.set(_questions(ref.id).doc(q.id), q.toMap());
    }
    await batch.commit();
  }

  Stream<List<ExamModel>> _watch(Query<Map<String, dynamic>> query) =>
      query.snapshots().map((s) => s.docs.map((d) =>
          ExamModel.fromMap(d.id, d.data())).toList());

  @override
  Stream<List<ExamModel>> getExams() => _watch(_exams);
  @override
  Stream<List<ExamModel>> getExamsByCategory(String categoryId) =>
      _watch(_exams.where('categoryId', isEqualTo: categoryId));
  @override
  Future<ExamModel?> getExamById(String id) async {
    final d = await _exams.doc(id).get();
    return d.exists ? ExamModel.fromMap(id, d.data()!) : null;
  }
  @override
  Future<void> createExam(ExamModel exam) =>
      _exams.doc(exam.id.isEmpty ? null : exam.id).set(exam.toMap());
  @override
  Future<void> updateExam(ExamModel exam) =>
      _exams.doc(exam.id).update(exam.toMap());
  @override
  Future<void> deleteExam(String id) async {
    final snapshot = await _questions(id).get();
    final batch = db.batch();
    for (final q in snapshot.docs) {
      batch.delete(q.reference);
    }
    batch.delete(_exams.doc(id));
    await batch.commit();
  }
  @override
  Future<List<QuestionModel>> getQuestions(String examId) async {
    final s = await _questions(examId).get();
    return s.docs.map((d) => QuestionModel.fromMap(d.id, d.data())).toList();
  }
  @override
  Future<void> addQuestion(String examId, QuestionModel question) =>
      _questions(examId).doc(question.id.isEmpty ? null : question.id)
          .set(question.toMap());
  @override
  Future<void> updateQuestion(String examId, QuestionModel question) =>
      _questions(examId).doc(question.id).update(question.toMap());
  @override
  Future<void> deleteQuestion(String examId, String questionId) =>
      _questions(examId).doc(questionId).delete();
}
