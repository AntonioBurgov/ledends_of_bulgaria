import 'question.dart';

// Ниво в рамките на една историческа епоха
class LevelModel {
  final String id;
  final String epochId;
  final String title;
  final String monument; // Emoji на паметника
  final int order;       // Позиция в епохата (1, 2, 3, 4)
  bool isUnlocked;
  int starsEarned;       // 0, 1, 2 или 3 звезди
  final List<Question> questions;

  LevelModel({
    required this.id,
    required this.epochId,
    required this.title,
    required this.monument,
    required this.order,
    required this.questions,
    this.isUnlocked = false,
    this.starsEarned = 0,
  });

  bool get isCompleted => starsEarned > 0;

  factory LevelModel.fromJson(Map<String, dynamic> json, String epochId) {
    final questionsJson = json['questions'] as List<dynamic>;
    return LevelModel(
      id: json['id'] as String,
      epochId: epochId,
      title: json['title'] as String,
      monument: json['monument'] as String,
      order: json['order'] as int,
      questions: questionsJson
          .map((q) => Question.fromJson(q as Map<String, dynamic>, json['id'] as String))
          .toList(),
    );
  }
}
