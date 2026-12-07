class ExamModel {
  final String id;
  final String categoryId;
  final String title;
  final DateTime date;
  final int duration;
  final bool showFinalScore;

  const ExamModel({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.date,
    required this.duration,
    required this.showFinalScore,
  });

  Map<String, dynamic> toMap() {
    return {
      'categoryId': categoryId,
      'title': title,
      'date': date.toIso8601String(),
      'duration': duration,
      'showFinalScore': showFinalScore,
    };
  }

  factory ExamModel.fromMap(String id, Map<String, dynamic> map) {
    return ExamModel(
      id: id,
      categoryId: map['categoryId'] as String,
      title: map['title'] as String,
      date: DateTime.parse(map['date'] as String),
      duration: map['duration'] as int,
      showFinalScore: map['showFinalScore'] as bool,
    );
  }
}
