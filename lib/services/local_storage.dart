import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';

class LocalStorage {
  static const String taskBoxName = 'tasksBox';

  static Future<void> init() async {
    await Hive.initFlutter();
    // Aquí se deben registrar los adapters necesarios
    // Ejemplo: Hive.registerAdapter(TaskAdapter());
  }

  static Future<Box> openBox() async {
    return await Hive.openBox(taskBoxName);
  }

  static Future<void> closeBox(Box box) async {
    await box.close();
  }
}
