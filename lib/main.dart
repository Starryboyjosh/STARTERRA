import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/task.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'services/notifications_service.dart';
import 'package:window_manager/window_manager.dart'; // <-- Agrega esto

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa notificaciones solo si NO estás en Windows, Linux o macOS
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    await NotificationsService.initialize();
  }

  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());

  await Hive.openBox<Task>('tasksBox');

  // Cambia el título de la ventana
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    windowManager.setTitle('STARTERRA');
  }

  runApp(const MyApp());
}