import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/task.dart';
import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'config/config_provider.dart';
import 'app.dart'; // <-- Asegúrate de tener este archivo
import 'services/notifications_service.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    await NotificationsService.initialize();
  }

  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasksBox');

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }

  final config = AppConfig();
  runApp(ConfigProvider(
    config: config,
    child: const MyApp(), // <-- MyApp debe estar definido en app.dart
  ));
}