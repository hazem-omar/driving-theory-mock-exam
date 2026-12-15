/// A question document from exams/{examId}/questions.
class Question {
  final String id;
  final String text;

  const Question({required this.id, required this.text});

  factory Question.fromDoc(String id, Map<String, dynamic> data) {
    return Question(id: id, text: data['text'] as String? ?? '');
  }
}
