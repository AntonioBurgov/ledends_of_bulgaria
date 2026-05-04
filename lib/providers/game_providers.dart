import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/epoch.dart';
import '../models/hero_class.dart';
import '../services/game_service.dart';
import '../services/storage_service.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

// Зарежда всички епохи от JSON
final epochsProvider = FutureProvider<List<Epoch>>((ref) async {
  return GameService.instance.loadEpochs();
});

// Избраният герой
final selectedHeroProvider = StateProvider<HeroClass?>((ref) {
  final heroId = StorageService.instance.getSelectedHero();
  if (heroId == null) return null;
  try {
    return HeroClass.all.firstWhere((h) => h.id == heroId);
  } catch (_) {
    return null;
  }
});

// Общ брой точки
final totalScoreProvider = Provider<int>((ref) {
  return StorageService.instance.getTotalScore();
});

// Брой завършени нива
final completedLevelsProvider = Provider<int>((ref) {
  return GameService.instance.getCompletedLevelsCount();
});

// Потребителско име
final usernameProvider = StateProvider<String>((ref) {
  return StorageService.instance.getUsername() ?? 'Герой';
});

// Настройка: звук вкл/изкл
final soundEnabledProvider = StateProvider<bool>((ref) {
  return StorageService.instance.getSetting('sound', defaultValue: true) as bool;
});

// Настройка: нотификации вкл/изкл
final notificationsEnabledProvider = StateProvider<bool>((ref) {
  return StorageService.instance.getSetting('notifications', defaultValue: true) as bool;
});

// Профилна снимка (път до файл)
final profilePhotoProvider = StateProvider<String?>((ref) {
  return StorageService.instance.getProfilePhoto();
});
