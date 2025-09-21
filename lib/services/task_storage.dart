// lib/services/task_storage.dart

import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';
import 'package:flutter/foundation.dart';

// --- FUNCIÓN AUXILIAR AÑADIDA ---
// Compara dos fechas ignorando la hora.
bool isSameDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) {
    return false;
  }
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
// ---------------------------------

class TaskStorage {
  static const String boxName = 'tasksBox';

  static Box<Task> _getBox() {
    return Hive.box<Task>(boxName);
  }

  static Future<void> addTask(Task task) async {
    final box = _getBox();
    await box.add(task);

    if (task.type == 'robot' &&
        task.durationDays != null &&
        task.durationDays! > 0) {
      final baseHarvestDate = task.time.add(Duration(days: task.durationDays!));
      final harvestTask = Task(
        type: 'usuario',
        title: 'Cosechar ${task.title.replaceAll("Plantar en", "").trim()}',
        time: baseHarvestDate,
      );
      await box.add(harvestTask);
    }
  }

  static Future<void> updateTask(dynamic key, Task task) async {
    final box = _getBox();
    await box.put(key, task);
  }

  static Future<void> deleteTask(dynamic key) async {
    final box = _getBox();
    await box.delete(key);
  }

  static List<Task> getTasksForDay(DateTime day) {
    final box = _getBox();
    // Ahora 'isSameDay' está definida y la puede encontrar.
    return box.values.where((task) => isSameDay(task.time, day)).toList();
  }
}
