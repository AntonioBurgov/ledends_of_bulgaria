import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'models/score_history.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. Заключваме екрана
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // 2. Инициализираме Hive
    await Hive.initFlutter();
    
    // 3. Регистрираме адаптера
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ScoreHistoryAdapter());
    }
    
    // 4. Отваряме кутиите една по една с обработка на грешки
    await _openHiveBox<ScoreHistory>('scores');
    await _openHiveBox('settings');
    await _openHiveBox('progress');

    // 5. Нотификации
    try {
      await NotificationService.instance.init();
    } catch (e) {
      debugPrint('Notification Error: $e');
    }

  } catch (e) {
    debugPrint('!!! CRITICAL INIT ERROR: $e');
    // Тук може да добавите код за изтриване на повредена база данни, ако е необходимо
  }

  runApp(
    const ProviderScope(
      child: LegendiBulgariaApp(),
    ),
  );
}

/// Помощна функция за безопасно отваряне на Hive Box
Future<void> _openHiveBox<T>(String name) async {
  try {
    await Hive.openBox<T>(name);
  } catch (e) {
    debugPrint('Error opening box $name: $e. Attempting to delete and reopen...');
    await Hive.deleteBoxFromDisk(name);
    await Hive.openBox<T>(name);
  }
}
