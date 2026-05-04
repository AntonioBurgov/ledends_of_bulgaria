import 'package:hive/hive.dart';

part 'score_history.g.dart';

// Записва всяко изиграно ниво в Hive
@HiveType(typeId: 0)
class ScoreHistory extends HiveObject {
  @HiveField(0)
  final String levelId;

  @HiveField(1)
  final int score;

  @HiveField(2)
  final DateTime completedAt;

  @HiveField(3)
  final int starsEarned;

  @HiveField(4)
  final int timeSpentSeconds;

  ScoreHistory({
    required this.levelId,
    required this.score,
    required this.completedAt,
    required this.starsEarned,
    required this.timeSpentSeconds,
  });
}
