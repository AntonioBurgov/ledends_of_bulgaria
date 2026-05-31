import 'package:hive_flutter/hive_flutter.dart';
import '../models/score_history.dart';

// ─── Exceptions ──────────────────────────────────────────────────────────────
class StorageException implements Exception {
  final String message;
  const StorageException(this.message);
  @override
  String toString() => 'StorageException: $message';
}

// ─── StorageService ──────────────────────────────────────────────────────────
// Отговаря за: Hive четене/писане на резултати и прогрес
// Автор: Антонио Бургов
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const String _scoresBox   = 'scores';
  static const String _progressBox = 'progress';
  static const String _settingsBox = 'settings';

  // ── Резултати ──────────────────────────────────────────────────────────────
  Future<void> saveScore({
    required String levelId,
    required int score,
    required int starsEarned,
    required int timeSpentSeconds,
  }) async {
    try {
      final box = Hive.box<ScoreHistory>(_scoresBox);
      final entry = ScoreHistory(
        levelId: levelId,
        score: score,
        completedAt: DateTime.now(),
        starsEarned: starsEarned,
        timeSpentSeconds: timeSpentSeconds,
      );
      await box.add(entry);
    } on HiveError catch (e) {
      throw StorageException('Неуспешен запис на резултат: $e');
    }
  }

  List<ScoreHistory> getAllScores() {
    try {
      final box = Hive.box<ScoreHistory>(_scoresBox);
      return box.values.toList()
        ..sort((a, b) => b.score.compareTo(a.score));
    } on HiveError catch (e) {
      throw StorageException('Грешка при четене на резултати: $e');
    }
  }

  int getTotalScore() {
    try {
      return getAllScores().fold(0, (sum, s) => sum + s.score);
    } catch (_) {
      return 0;
    }
  }

  int getBestScoreForLevel(String levelId) {
    try {
      final scores = getAllScores().where((s) => s.levelId == levelId);
      if (scores.isEmpty) return 0;
      return scores.map((s) => s.score).reduce((a, b) => a > b ? a : b);
    } catch (_) {
      return 0;
    }
  }

  // ── Прогрес на нивата ─────────────────────────────────────────────────────
  Future<void> unlockLevel(String levelId) async {
    try {
      final box = Hive.box(_progressBox);
      final unlocked = List<String>.from(box.get('unlocked', defaultValue: ['thrace_1']) as List);
      if (!unlocked.contains(levelId)) {
        unlocked.add(levelId);
        await box.put('unlocked', unlocked);
      }
    } on HiveError catch (e) {
      throw StorageException('Грешка при отключване на ниво: $e');
    }
  }

  List<String> getUnlockedLevels() {
    try {
      final box = Hive.box(_progressBox);
      return List<String>.from(box.get('unlocked', defaultValue: ['thrace_1']) as List);
    } catch (_) {
      return ['thrace_1'];
    }
  }

  Future<void> saveStarsForLevel(String levelId, int stars) async {
    try {
      final box = Hive.box(_progressBox);
      final current = box.get('stars_$levelId', defaultValue: 0) as int;
      if (stars > current) {
        await box.put('stars_$levelId', stars);
      }
    } on HiveError catch (e) {
      throw StorageException('Грешка при запис на звезди: $e');
    }
  }

  int getStarsForLevel(String levelId) {
    try {
      return Hive.box(_progressBox).get('stars_$levelId', defaultValue: 0) as int;
    } catch (_) {
      return 0;
    }
  }

  // ── Настройки ─────────────────────────────────────────────────────────────
  Future<void> saveSetting(String key, dynamic value) async {
    try {
      await Hive.box(_settingsBox).put(key, value);
    } on HiveError catch (e) {
      throw StorageException('Грешка при запис на настройка: $e');
    }
  }

  dynamic getSetting(String key, {dynamic defaultValue}) {
    try {
      return Hive.box(_settingsBox).get(key, defaultValue: defaultValue);
    } catch (_) {
      return defaultValue;
    }
  }

  // ── Избран герой ──────────────────────────────────────────────────────────
  Future<void> saveSelectedHero(String heroId) async {
    await saveSetting('hero_id', heroId);
  }

  String? getSelectedHero() {
    return getSetting('hero_id') as String?;
  }

  String? getUsername() {
    return getSetting('username') as String?;
  }

  Future<void> saveUsername(String name) async {
    await saveSetting('username', name);
  }

  Future<void> saveProfilePhoto(String path) async {
    await saveSetting('profile_photo', path);
  }

  String? getProfilePhoto() {
    return getSetting('profile_photo') as String?;
  }

  // ── Рестарт – изтрива целия прогрес (точки, звезди, отключени нива, daily)
  Future<void> resetAllProgress() async {
    try {
      await Hive.box<ScoreHistory>(_scoresBox).clear();
      final progress = Hive.box(_progressBox);
      await progress.clear();
      await progress.put('unlocked', ['thrace_1']);
      await Hive.box(_settingsBox).delete('daily_date');
      await Hive.box(_settingsBox).delete('daily_score');
    } on HiveError catch (e) {
      throw StorageException('Грешка при рестарт: $e');
    }
  }
}
