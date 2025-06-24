import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/task.dart';
import '../services/local_storage.dart';
import '../services/notifications_service.dart';

class SchedulerView extends StatefulWidget {
  const SchedulerView({super.key});

  @override
  State<SchedulerView> createState() => _SchedulerViewState();
}

class _SchedulerViewState extends State<SchedulerView> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final List<Task> _tareas = [];

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final saved = await LocalStorage.loadTasks();
    setState(() => _tareas.addAll(saved));
  }

  Future<void> _saveTasks() async {
    await LocalStorage.saveTasks(_tareas);
  }

  Future<void> _showAddTaskDialog() async {
    TaskType type = TaskType.plantar;
    TimeOfDay time = TimeOfDay.now();
    String plant = '';
    Duration growTime = const Duration(days: 7);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Nueva Tarea'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButton<TaskType>(
                    value: type,
                    items:
                        TaskType.values.map((t) {
                          return DropdownMenuItem(
                            value: t,
                            child: Text(t.name.toUpperCase()),
                          );
                        }).toList(),
                    onChanged: (v) => setState(() => type = v!),
                  ),
                  if (type != TaskType.regar)
                    TextField(
                      decoration: const InputDecoration(labelText: 'Planta'),
                      onChanged: (v) => plant = v,
                    ),
                  if (type == TaskType.plantar)
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Días hasta cosecha',
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (v) {
                        final d = int.tryParse(v);
                        if (d != null) growTime = Duration(days: d);
                      },
                    ),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: time,
                      );
                      if (picked != null) time = picked;
                    },
                    child: const Text('Seleccionar Hora'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Salir'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (type != TaskType.regar && plant.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nombre de planta obligatorio'),
                        ),
                      );
                      return;
                    }

                    final dt = _selectedDay!;
                    final dtf = DateTime(
                      dt.year,
                      dt.month,
                      dt.day,
                      time.hour,
                      time.minute,
                    );

                    // Generar IDs únicos
                    final notifId = DateTime.now().millisecondsSinceEpoch;
                    int? cosechaId;

                    await scheduleNotification(
                      id: notifId,
                      title: 'Tarea: ${type.name}',
                      body: 'Planta: $plant',
                      scheduledTime: dtf,
                    );

                    if (type == TaskType.plantar) {
                      final fechaC = dtf.add(growTime);
                      cosechaId = notifId + 1;
                      await scheduleNotification(
                        id: cosechaId,
                        title: 'Hora de cosechar',
                        body: 'Planta: $plant',
                        scheduledTime: fechaC,
                      );
                    }

                    final newTask = Task(
                      tipo: type,
                      fechaHora: dtf,
                      planta: plant.isNotEmpty ? plant : null,
                      tiempoCrecimiento:
                          type == TaskType.plantar ? growTime : null,
                      notificationId: notifId,
                      cosechaNotificationId: cosechaId,
                    );

                    setState(() => _tareas.add(newTask));
                    await _saveTasks();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Agregar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteTask(Task t) async {
    if (t.notificationId != null) {
      await cancelNotification(t.notificationId!);
    }
    if (t.cosechaNotificationId != null) {
      await cancelNotification(t.cosechaNotificationId!);
    }
    setState(() => _tareas.remove(t));
    await _saveTasks();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tarea eliminada')));
  }

  @override
  Widget build(BuildContext c) {
    final r = _selectedDay!;
    final tasksRobot =
        _tareas.where((t) {
          return (t.tipo == TaskType.plantar || t.tipo == TaskType.regar) &&
              t.fechaHora.year == r.year &&
              t.fechaHora.month == r.month &&
              t.fechaHora.day == r.day;
        }).toList();

    final tasksUser =
        _tareas.where((t) {
          final manual =
              t.tipo == TaskType.cosechar &&
              t.fechaHora.year == r.year &&
              t.fechaHora.month == r.month &&
              t.fechaHora.day == r.day;

          final auto =
              t.tipo == TaskType.plantar &&
              t.fechaCosechaEsperada != null &&
              t.fechaCosechaEsperada!.year == r.year &&
              t.fechaCosechaEsperada!.month == r.month &&
              t.fechaCosechaEsperada!.day == r.day;

          return manual || auto;
        }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Scheduler')),
      body: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate:
                (d) => d.year == r.year && d.month == r.month && d.day == r.day,
            onDaySelected:
                (d, f) => setState(() {
                  _selectedDay = d;
                  _focusedDay = f;
                }),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _showAddTaskDialog,
            child: const Text('Agregar Tarea'),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                const Text(
                  'Tareas del Robot',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (tasksRobot.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('No hay tareas del robot hoy.'),
                  ),
                ...tasksRobot.map(
                  (t) => ListTile(
                    leading: Icon(
                      t.tipo == TaskType.plantar
                          ? Icons.local_florist
                          : Icons.water_drop,
                    ),
                    title: Text(
                      '${t.tipo.name.toUpperCase()} ${t.planta ?? ''}',
                    ),
                    subtitle: Text(
                      'Hora: ${t.fechaHora.hour.toString().padLeft(2, '0')}:${t.fechaHora.minute.toString().padLeft(2, '0')}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteTask(t),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tareas del Usuario',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (tasksUser.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Nada pendiente para el usuario hoy.'),
                  ),
                ...tasksUser.map(
                  (t) => ListTile(
                    leading: const Icon(Icons.eco),
                    title: Text(
                      t.tipo == TaskType.plantar
                          ? 'Cosechar ${t.planta}'
                          : 'COSECHAR ${t.planta}',
                    ),
                    subtitle: Text(
                      t.tipo == TaskType.plantar
                          ? 'Plantado: ${t.fechaHora.toLocal().toString().split(' ')[0]}'
                          : 'Hora: ${t.fechaHora.hour.toString().padLeft(2, '0')}:${t.fechaHora.minute.toString().padLeft(2, '0')}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteTask(t),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
