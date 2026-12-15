class QuestionModel {
  final String id;
  final String text;

  const QuestionModel({required this.id, required this.text});

  Map<String, dynamic> toMap() {
    return {'text': text};
  }

  factory QuestionModel.fromMap(String id, Map<String, dynamic> map) {
    return QuestionModel(id: id, text: map['text'] as String);
  }
}
