import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/task.dart';
import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'config/config_provider.dart';
import 'app.dart';
import 'services/notifications_service.dart';
import 'package:window_manager/window_manager.dart';
import 'views/splash_loading_screen.dart';
import 'package:intl/date_symbol_data_local.dart'; // <-- Importación necesaria

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting(
    'es_ES',
    null,
  ); // <-- Inicializa el locale español
  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasksBox');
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
          // Cuando termine la carga, muestra la app principal
          runApp(ConfigProvider(config: AppConfig(), child: const MyApp()));
        },
      ),
    ),
  );
}
