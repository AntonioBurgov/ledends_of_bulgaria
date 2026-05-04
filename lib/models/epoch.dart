import 'package:flutter/material.dart';
import 'level_model.dart';

// Историческа епоха – съдържа нива
class Epoch {
  final String id;
  final String name;
  final String period;
  final String emoji;
  final Color color;
  final int order;
  final List<LevelModel> levels;

  const Epoch({
    required this.id,
    required this.name,
    required this.period,
    required this.emoji,
    required this.color,
    required this.order,
    required this.levels,
  });

  int get completedLevels => levels.where((l) => l.isCompleted).length;
  bool get isUnlocked => order == 1 || levels.isNotEmpty;

  factory Epoch.fromJson(Map<String, dynamic> json) {
    final levelsJson = json['levels'] as List<dynamic>;
    final levels = levelsJson
        .map((l) => LevelModel.fromJson(l as Map<String, dynamic>, json['id'] as String))
        .toList();

    // Първото ниво на всяка епоха е отключено по подразбиране
    if (levels.isNotEmpty) levels.first.isUnlocked = true;

    return Epoch(
      id: json['id'] as String,
      name: json['name'] as String,
      period: json['period'] as String,
      emoji: json['emoji'] as String,
      color: Color(int.parse('0xFF${json['color'] as String}')),
      order: json['order'] as int,
      levels: levels,
    );
  }
}
