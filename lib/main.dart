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
import 'views/splash_loading_screen.dart';

// <-- STEP 1: Import the new service -->
import 'services/http_robot_service.dart';

// <-- This import is no longer needed -->
// import 'services/mqtt_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES', null);

  // --- This Hive and Window Manager setup is perfect, no changes needed ---
  final appSupportDir = await getApplicationSupportDirectory();
  await Hive.initFlutter(appSupportDir.path);
  Hive.registerAdapter(TaskAdapter());
  try {
    await Hive.openBox<Task>('tasksBox');
  } catch (e) {
    debugPrint('⚠ Error al abrir tasksBox: $e');
    if (Hive.isBoxOpen('tasksBox')) {
      await Hive.box('tasksBox').close();
    }
    await Hive.deleteBoxFromDisk('tasksBox');
    await Hive.openBox<Task>('tasksBox');
    debugPrint('✅ tasksBox fue reseteada.');
  }
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }
  // --- End of unchanged setup code ---

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      home: SplashLoadingScreen(
        onInit: () async {
          // This second runApp launches your main application after the splash screen
          runApp(
            MultiProvider(
              providers: [
                // <-- STEP 2: Replace the old MqttService provider... -->
                // ChangeNotifierProvider(create: (_) => MqttService()),

                // <-- ...with the new HttpRobotService provider. -->
                Provider<HttpRobotService>(create: (_) => HttpRobotService()),
              ],
              child: ConfigProvider(config: AppConfig(), child: const MyApp()),
            ),
          );
        },
      ),
    ),
  );
}
