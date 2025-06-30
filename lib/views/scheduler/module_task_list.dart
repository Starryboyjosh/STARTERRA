import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../../services/task_storage.dart';
import 'package:hive/hive.dart';

class TaskList extends StatelessWidget {
  final DateTime day;
  final VoidCallback onRefresh;

  const TaskList({super.key, required this.day, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final tasksForDay = TaskStorage.getTasksForDay(day);
    final robotTasks = tasksForDay.where((t) => t.isRobotTask).toList();
    final humanTasks = tasksForDay.where((t) => !t.isRobotTask).toList();

    IconData _getIcon(Task t) {
      if (t.title.toLowerCase().contains('regar')) {
        return Icons.water_drop;
      } else if (t.title.toLowerCase().contains('sembrar')) {
        return Icons.grass;
      } else if (t.title.toLowerCase().contains('cosechar')) {
        return Icons.agriculture; // Icono para cosechar
      } else {
        return Icons.task;
      }
    }

    return ListView(
      children: [
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'ROBOT',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        if (robotTasks.isEmpty)
          const ListTile(title: Text('No hay tareas programadas para hoy')),
        ...robotTasks.map(
          (t) => ListTile(
            leading: Icon(_getIcon(t)),
            title: Text(t.title),
            subtitle: Text(
              '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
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
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'HUMANO',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        if (humanTasks.isEmpty)
          const ListTile(title: Text('No hay tareas del humano para hoy')),
        ...humanTasks.map(
          (t) => ListTile(
            leading: Icon(_getIcon(t)),
            title: Text(t.title),
            subtitle: Text(
              '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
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
