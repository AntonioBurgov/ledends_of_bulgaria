import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/epoch.dart';
import '../models/level_model.dart';
import '../models/question.dart';
import 'storage_service.dart';

// ─── Exceptions ──────────────────────────────────────────────────────────────
class GameException implements Exception {
  final String message;
  const GameException(this.message);
  @override
  String toString() => 'GameException: $message';
}

// ─── GameService ─────────────────────────────────────────────────────────────
// Отговаря за: игрова логика, точки, отключване на нива
// Автор: Антонио Бургов
class GameService {
  GameService._();
  static final GameService instance = GameService._();

  List<Epoch> _epochs = [];
  bool _isLoaded = false;

  // ── Зареждане на данните от JSON ──────────────────────────────────────────
  Future<List<Epoch>> loadEpochs() async {
    if (_isLoaded) return _epochs;
    try {
      final jsonString = await rootBundle.loadString('assets/data/questions.json');
      final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;
      final epochsJson = jsonData['epochs'] as List<dynamic>;

      _epochs = epochsJson
          .map((e) => Epoch.fromJson(e as Map<String, dynamic>))
          .toList();

      // Прилагаме запазения прогрес от Hive
      _applyProgress();

      _isLoaded = true;
      return _epochs;
    } catch (e) {
      throw GameException('Грешка при зареждане на въпросите: $e');
    }
  }

  // Прилага кои нива са отключени и колко звезди имат
  void _applyProgress() {
    final unlocked = StorageService.instance.getUnlockedLevels();
    for (final epoch in _epochs) {
      for (final level in epoch.levels) {
        level.isUnlocked = unlocked.contains(level.id);
        level.starsEarned = StorageService.instance.getStarsForLevel(level.id);
      }
    }
  }

  List<Epoch> get epochs => _epochs;

  // ── Намиране на ниво по ID ────────────────────────────────────────────────
  LevelModel? getLevelById(String levelId) {
    try {
      for (final epoch in _epochs) {
        for (final level in epoch.levels) {
          if (level.id == levelId) return level;
        }
      }
      return null;
    } catch (e) {
      throw GameException('Грешка при намиране на ниво: $e');
    }
  }

  // ── Проверка на отговор и изчисляване на точки ───────────────────────────
  int calculateScore({
    required Question question,
    required int selectedIndex,
    required int timeSpentSeconds,
  }) {
    try {
      if (!question.isCorrect(selectedIndex)) return 0;

      int score = 100;

      // Бонус за бърз отговор (под 10 секунди)
      if (timeSpentSeconds < 10) { score += 50; }
      else if (timeSpentSeconds < 20) { score += 25; }

      // Бонус от въпроса
      score += question.bonusPoints;

      return score;
    } catch (e) {
      throw GameException('Грешка при изчисляване на точки: $e');
    }
  }

  // Изчислява звезди (0-3) спрямо верни отговори
  int calculateStars(int correctAnswers, int totalQuestions) {
    final ratio = correctAnswers / totalQuestions;
    if (ratio >= 1.0) return 3;
    if (ratio >= 0.6) return 2;
    if (ratio > 0.0) return 1;
    return 0;
  }

  // ── Завършване на ниво ────────────────────────────────────────────────────
  Future<void> completeLevel({
    required String levelId,
    required int totalScore,
    required int starsEarned,
    required int timeSpentSeconds,
  }) async {
    try {
      // Записваме резултата
      await StorageService.instance.saveScore(
        levelId: levelId,
        score: totalScore,
        starsEarned: starsEarned,
        timeSpentSeconds: timeSpentSeconds,
      );

      // Записваме звездите
      await StorageService.instance.saveStarsForLevel(levelId, starsEarned);

      // Отключваме следващото ниво
      final nextId = _getNextLevelId(levelId);
      if (nextId != null) {
        await StorageService.instance.unlockLevel(nextId);
        // Обновяваме в паметта
        final nextLevel = getLevelById(nextId);
        nextLevel?.isUnlocked = true;
      }

      // Отбелязваме текущото като завършено
      final current = getLevelById(levelId);
      current?.starsEarned = starsEarned;
    } on StorageException {
      rethrow;
    } catch (e) {
      throw GameException('Грешка при завършване на ниво: $e');
    }
  }

  // Намира ID на следващото ниво (може да е в следваща епоха)
  String? _getNextLevelId(String currentLevelId) {
    for (int i = 0; i < _epochs.length; i++) {
      final epoch = _epochs[i];
      for (int j = 0; j < epoch.levels.length; j++) {
        if (epoch.levels[j].id == currentLevelId) {
          // Следващо ниво в същата епоха
          if (j + 1 < epoch.levels.length) {
            return epoch.levels[j + 1].id;
          }
          // Първото ниво на следващата епоха
          if (i + 1 < _epochs.length) {
            return _epochs[i + 1].levels.first.id;
          }
          return null; // Последното ниво в играта
        }
      }
    }
    return null;
  }

  // Проверява дали нивото е последното в играта
  bool isLastLevel(String levelId) => _getNextLevelId(levelId) == null;

  // Общ брой точки
  int getTotalScore() => StorageService.instance.getTotalScore();

  // Брой завършени нива
  int getCompletedLevelsCount() {
    return _epochs
        .expand((e) => e.levels)
        .where((l) => l.isCompleted)
        .length;
  }

  // Рестарт (за тестване)
  void reset() {
    _epochs = [];
    _isLoaded = false;
  }
}
