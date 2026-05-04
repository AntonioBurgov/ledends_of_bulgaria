// Въпрос с 4 варианта за отговор
class Question {
  final String id;
  final String levelId;
  final String text;
  final List<String> options; // Винаги 4 варианта
  final int correctIndex;     // 0-3
  final String hint;
  final int bonusPoints;      // Допълнителни точки за бърз отговор

  const Question({
    required this.id,
    required this.levelId,
    required this.text,
    required this.options,
    required this.correctIndex,
    required this.hint,
    this.bonusPoints = 0,
  });

  // Проверява дали даден индекс е верен
  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;

  // Десериализация от JSON
  factory Question.fromJson(Map<String, dynamic> json, String levelId) {
    return Question(
      id: json['id'] as String,
      levelId: levelId,
      text: json['text'] as String,
      options: List<String>.from(json['options'] as List),
      correctIndex: json['correctIndex'] as int,
      hint: json['hint'] as String,
      bonusPoints: (json['bonusPoints'] as int?) ?? 0,
    );
  }
}
