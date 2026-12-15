class AnswerKeyModel {
  final String questionId;
  final bool correctAnswer;

  const AnswerKeyModel({required this.questionId, required this.correctAnswer});

  Map<String, dynamic> toMap() {
    return {'correctAnswer': correctAnswer};
  }

  factory AnswerKeyModel.fromMap(String questionId, Map<String, dynamic> map) {
    return AnswerKeyModel(
      questionId: questionId,
      correctAnswer: map['correctAnswer'] as bool,
    );
  }
}
