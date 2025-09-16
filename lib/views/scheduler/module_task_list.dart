import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../../services/task_storage.dart';
import 'package:hive/hive.dart';
import '../../config/config_provider.dart';

class TaskList extends StatelessWidget {
  final DateTime day;
  final VoidCallback onRefresh;

  const TaskList({super.key, required this.day, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final tasksForDay = TaskStorage.getTasksForDay(day);
    final robotTasks = tasksForDay.where((t) => t.isRobotTask).toList();
    final usuarioTasks = tasksForDay.where((t) => !t.isRobotTask).toList();

    IconData _getIcon(Task t) {
      if (t.title.toLowerCase().contains('regar')) {
        return Icons.water_drop;
      } else if (t.title.toLowerCase().contains('sembrar')) {
        return Icons.grass;
      } else if (t.title.toLowerCase().contains('cosechar')) {
        return Icons.agriculture;
      } else {
        return Icons.task;
      }
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'ROBOT',
            style: TextStyle(
              fontSize: 18 * config.fontScale,
              fontWeight: FontWeight.bold,
              color: config.accentColor,
              fontFamily: 'Century_Gothic',
            ),
          ),
        ),
        if (robotTasks.isEmpty)
          ListTile(
            title: Text(
              'No hay tareas programadas para hoy',
              style: TextStyle(color: config.textColor),
            ),
          ),
        ...robotTasks.map(
          (t) => ListTile(
            leading: Icon(_getIcon(t), color: config.accentColor),
            title: Text(t.title, style: TextStyle(color: config.textColor)),
            subtitle: Text(
              '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}',
              style: TextStyle(color: config.textColor.withOpacity(0.7)),
            ),
            trailing: IconButton(
              icon: Icon(Icons.delete, color: Colors.redAccent),
              onPressed: () async {
                final box = Hive.box<Task>(TaskStorage.boxName);
                final index = box.values.toList().indexOf(t);
                if (index != -1) {
                  await TaskStorage.deleteTask(index);
                  onRefresh();
                }
              },
            ),
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'USUARIO',
            style: TextStyle(
              fontSize: 18 * config.fontScale,
              fontWeight: FontWeight.bold,
              color: config.accentColor,
              fontFamily: 'Century_Gothic',
            ),
          ),
        ),
        if (usuarioTasks.isEmpty)
          ListTile(
            title: Text(
              'No hay tareas del usuario para hoy',
              style: TextStyle(color: config.textColor),
            ),
          ),
        ...usuarioTasks.map(
          (t) => ListTile(
            leading: Icon(_getIcon(t), color: config.accentColor),
            title: Text(t.title, style: TextStyle(color: config.textColor)),
            subtitle: Text(
              '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}',
              style: TextStyle(color: config.textColor.withOpacity(0.7)),
            ),
            trailing: IconButton(
              icon: Icon(Icons.delete, color: Colors.redAccent),
              onPressed: () async {
                final box = Hive.box<Task>(TaskStorage.boxName);
                final index = box.values.toList().indexOf(t);
                if (index != -1) {
                  await TaskStorage.deleteTask(index);
                  onRefresh();
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
