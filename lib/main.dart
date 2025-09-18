import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart'; // <-- 1. AÑADIDO: Importamos el paquete provider
import 'package:window_manager/window_manager.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'models/task.dart';
import 'config/app_config.dart';
import 'config/config_provider.dart';
import 'app.dart';
import 'services/notifications_service.dart';
import 'services/mqtt_service.dart'; // <-- 2. AÑADIDO: Importamos nuestro nuevo servicio MQTT
import 'views/splash_loading_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_ES', null);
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

  // La parte de la pantalla de Splash se queda exactamente igual
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: ThemeMode.system,
      home: SplashLoadingScreen(
        onInit: () async {
          // <-- 3. MODIFICADO: Aquí es donde inyectamos el servicio
          runApp(
            // MultiProvider nos permite añadir varios servicios fácilmente
            MultiProvider(
              providers: [
                // Proveedor para tu nuevo servicio MQTT
                ChangeNotifierProvider(create: (_) => MqttService()),
                // Podrías añadir más servicios aquí en el futuro
              ],
              // El hijo de MultiProvider es la misma estructura que ya tenías
              child: ConfigProvider(config: AppConfig(), child: const MyApp()),
            ),
          );
        },
      ),
    ),
  );
}
