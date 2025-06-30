import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart' as calendar;
import '../../models/task.dart';
import '../../services/task_storage.dart';
import '../views/scheduler/module_add_button.dart';
import '../views/scheduler/module_task_list.dart';
//import '../views/scheduler/module_utils.dart';

class SchedulerView extends StatefulWidget {
  const SchedulerView({Key? key}) : super(key: key);

  @override
  State<SchedulerView> createState() => _SchedulerViewState();
}

class _SchedulerViewState extends State<SchedulerView> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final selectedDay = _selectedDay ?? DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('Tareas')),
      body: Column(
        children: [
          calendar.TableCalendar<Task>(
            firstDay: DateTime.utc(2020),
            lastDay: DateTime.utc(2030),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => calendar.isSameDay(day, selectedDay),
            onDaySelected: (selected, focused) {
              setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              });
            },
            eventLoader: (day) => TaskStorage.getTasksForDay(day),
            calendarBuilders: calendar.CalendarBuilders(
              markerBuilder: (context, day, tasks) {
                if (tasks.isNotEmpty) {
                  return Positioned(
                    bottom: 1,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green,
                      ),
                    ),
                  );
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: TaskList(day: selectedDay, onRefresh: _refresh)),
        ],
      ),
      floatingActionButton: buildAddTaskButton(
        context: context,
        selectedDay: selectedDay,
        onTaskAdded: _refresh,
      ),
    );
  }
}
