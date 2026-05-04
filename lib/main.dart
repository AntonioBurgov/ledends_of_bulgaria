import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'models/score_history.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    // Заключваме екрана в Portrait режим
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Инициализираме Hive по-безопасно
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(0)) { // Проверка дали вече е регистриран
      Hive.registerAdapter(ScoreHistoryAdapter());
    }
    
    await Hive.openBox<ScoreHistory>('scores');
    await Hive.openBox('settings');
    await Hive.openBox('progress');

    // Инициализираме push нотификации
    try {
      await NotificationService.instance.init();
    } catch (e) {
      debugPrint('Грешка при нотификации: $e');
    }

  } catch (e) {
    debugPrint('Критична грешка при стартиране: $e');
  }

  runApp(
    const ProviderScope(
      child: LegendiBulgariaApp(),
    ),
  );
}
