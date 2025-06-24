import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

class LocalStorage {
  static const _key = 'tasks';
  static Future<void> saveTasks(List<Task> list) async {
    final p = await SharedPreferences.getInstance();
    final l = list.map((t) => json.encode(t.toJson())).toList();
    await p.setStringList(_key, l);
  }

  static Future<List<Task>> loadTasks() async {
    final p = await SharedPreferences.getInstance();
    final ls = p.getStringList(_key);
    if (ls == null) return [];
    return ls.map((j) => Task.fromJson(json.decode(j))).toList();
  }
}
