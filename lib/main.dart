// lib/main.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';

import 'models/task.dart';
import 'config/app_config.dart';
import 'config/config_provider.dart';
import 'app.dart';
import 'services/notifications_service.dart';
import 'services/mqtt_service.dart';
import 'views/splash_loading_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('es_ES', null);

  // 📌 Usa ApplicationSupportDirectory (más seguro que Documents)
  final appSupportDir = await getApplicationSupportDirectory();
  await Hive.initFlutter(appSupportDir.path);

  Hive.registerAdapter(TaskAdapter());

  // 🔹 Manejo seguro de tasksBox
  try {
    await Hive.openBox<Task>('tasksBox');
  } catch (e) {
    print('⚠ Error al abrir tasksBox: $e');

    if (Hive.isBoxOpen('tasksBox')) {
      await Hive.box('tasksBox').close();
    }

    await Hive.deleteBoxFromDisk('tasksBox');
    await Hive.openBox<Task>('tasksBox');
    print('✅ tasksBox fue reseteada.');
  }

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }

  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    await NotificationsService.initialize();
  }

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      home: SplashLoadingScreen(
        onInit: () async {
          runApp(
            MultiProvider(
              providers: [ChangeNotifierProvider(create: (_) => MqttService())],
              child: ConfigProvider(config: AppConfig(), child: const MyApp()),
            ),
          );
        },
      ),
    ),
  );
}