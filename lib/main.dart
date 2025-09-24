import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'models/task.dart';
import 'config/app_config.dart';
import 'config/config_provider.dart';
import 'app.dart';
import 'services/notifications_service.dart';
import 'services/mqtt_service.dart';
import 'views/splash_loading_screen.dart';

void main() async {
  // Ensure that Flutter bindings are initialized before calling native code.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting for the Spanish locale.
  await initializeDateFormatting('es_ES', null);

  // Initialize Hive for local database storage.
  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasksBox');

  // Perform desktop-specific initializations.
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }

  // Perform mobile-specific initializations.
  if (Platform.isAndroid || Platform.isIOS) {
    await NotificationsService.initialize();
  }

  // Run the app, starting with the splash screen.
  runApp(SplashApp(onInitializationComplete: () => runApp(const MainApp())));
}

/// A temporary app widget to show the splash screen.
class SplashApp extends StatelessWidget {
  final VoidCallback onInitializationComplete;

  const SplashApp({super.key, required this.onInitializationComplete});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashLoadingScreen(
        onInit: () async {
          // Here you could initialize services if needed, e.g., MqttService.
          // For this structure, the initialization is handled by the provider itself.
          onInitializationComplete();
        },
      ),
    );
  }
}

/// The main application widget, wrapped with all necessary providers.
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provides the MqttService instance to the entire widget tree.
        ChangeNotifierProvider(create: (_) => MqttService()),
        // Provides the AppConfig instance.
        Provider(create: (_) => AppConfig()),
        // You can add other providers here in the future.
      ],
      // The ConfigProvider is now part of the main app structure.
      child: ConfigProvider(config: AppConfig(), child: const MyApp()),
    );
  }
}
