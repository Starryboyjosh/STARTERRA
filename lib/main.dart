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
  // 1. Asegura que los bindings de Flutter estén listos.
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Inicializa el formato de fechas para español.
  await initializeDateFormatting('es_ES', null);

  // 3. Inicializa la base de datos local Hive.
  final appDocumentDir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(appDocumentDir.path);
  Hive.registerAdapter(TaskAdapter());

  // 🔹 Abrir la box de manera segura (si falla, se borra y se recrea)
  try {
    await Hive.openBox<Task>('tasksBox');
  } catch (e) {
    print('⚠️ Error al abrir tasksBox: $e');

    // Cerrar la box si ya estaba abierta
    if (Hive.isBoxOpen('tasksBox')) {
      await Hive.box('tasksBox').close();
    }

    // Borrar y volver a crear la box
    await Hive.deleteBoxFromDisk('tasksBox');
    await Hive.openBox<Task>('tasksBox');
  }

  // 4. Configuración específica para plataformas de escritorio.
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }

  // 5. Inicializa el servicio de notificaciones (solo en plataformas móviles).
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    await NotificationsService.initialize();
  }

  // 6. Inicia la aplicación mostrando una pantalla de carga.
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      home: SplashLoadingScreen(
        onInit: () async {
          // 7. Inyecta los servicios y lanza la aplicación principal.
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
