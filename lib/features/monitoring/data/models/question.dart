import '../fields.dart';

/// A True/False question, so the examiner can see what was asked.
class Question {
  final String text;
  final bool? correctAnswer;

  const Question({required this.text, this.correctAnswer});

  factory Question.fromMap(Map<String, dynamic> data) {
    final correct = data[Fields.correctAnswer];
    return Question(
      text: (data[Fields.questionText] ?? data['question'] ?? '').toString(),
      correctAnswer: correct is bool ? correct : null,
    );
  }
}
