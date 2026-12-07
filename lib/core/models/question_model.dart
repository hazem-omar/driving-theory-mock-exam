class QuestionModel {
  final String id;
  final String text;
  final bool correctAnswer;

  const QuestionModel({
    required this.id,
    required this.text,
    required this.correctAnswer,
  });

  Map<String, dynamic> toMap() {
    return {'text': text, 'correctAnswer': correctAnswer};
  }

  factory QuestionModel.fromMap(String id, Map<String, dynamic> map) {
    return QuestionModel(
      id: id,
      text: map['text'] as String,
      correctAnswer: map['correctAnswer'] as bool,
    );
  }
}
