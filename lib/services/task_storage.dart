import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';

class TaskStorage {
  static const String boxName = 'tasksBox';

  /// Guarda una tarea
  static Future<void> addTask(Task task) async {
    final box = Hive.box<Task>(boxName);
    await box.add(task);

    // Si la tarea es sembrar (tipo robot con duración)
    if (task.type == 'robot' && task.durationDays != null) {
      // Fecha base para cosecha
      final baseHarvestDate = task.time.add(Duration(days: task.durationDays!));

      // Crear tarea de cosecha como humana
      final harvestTask = Task(
        type: 'humano',
        title: 'Cosechar ${task.title}',
        time: baseHarvestDate,
      );

      await box.add(harvestTask);
    }
  }

  /// Elimina una tarea por índice
  static Future<void> deleteTask(int index) async {
    final box = Hive.box<Task>(boxName);
    await box.deleteAt(index);
  }

  /// Actualiza una tarea existente
  static Future<void> updateTask(int index, Task updatedTask) async {
    final box = Hive.box<Task>(boxName);
    await box.putAt(index, updatedTask);
  }

  /// Retorna todas las tareas como lista
  static List<Task> getAllTasks() {
    final box = Hive.box<Task>(boxName);
    return box.values.toList();
  }

  /// Filtra tareas por fecha (solo día, ignora hora)
  static List<Task> getTasksForDay(DateTime day) {
    final box = Hive.box<Task>(boxName);
    return box.values
        .where(
          (task) =>
              task.time.year == day.year &&
              task.time.month == day.month &&
              task.time.day == day.day,
        )
        .toList();
  }

  /// Borra todas las tareas (útil para pruebas)
  static Future<void> clearAll() async {
    final box = Hive.box<Task>(boxName);
    await box.clear();
  }
}
