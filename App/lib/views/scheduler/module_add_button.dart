import 'package:flutter/material.dart';
import 'module_task_dialogs.dart';

Widget buildAddTaskButton({
  required BuildContext context,
  required DateTime selectedDay,
  required VoidCallback onTaskAdded,
}) {
  return FloatingActionButton(
    onPressed: () {
      showAddTaskDialog(
        context: context,
        selectedDay: selectedDay,
        onTaskAdded: onTaskAdded,
      );
    },
    child: const Icon(Icons.add, size: 32),
  );
}
