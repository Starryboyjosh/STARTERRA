import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/task.dart'; // Asegúrate de importar el modelo correcto
import 'package:flutter/material.dart';
import 'app.dart'; // Asegúrate de que este archivo contenga la clase MyApp
import 'services/notifications_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa notificaciones solo si NO estás en Windows, Linux o macOS
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    await NotificationsService.initialize();
  }

  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());

  await Hive.openBox<Task>('tasksBox');

  runApp(const MyApp());
}
