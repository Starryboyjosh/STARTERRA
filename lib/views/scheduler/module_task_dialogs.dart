import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../../services/task_storage.dart';

// Lista de tipos de tarea permitidos
const List<String> tiposDisponibles = ['Regar', 'Sembrar', 'Recordatorio'];

Future<void> showAddTaskDialog({
  required BuildContext context,
  required DateTime selectedDay,
  required VoidCallback onTaskAdded,
}) async {
  final formKey = GlobalKey<FormState>();
  String tipo = tiposDisponibles.first;
  String descripcion = '';
  TimeOfDay hora = TimeOfDay.now();
  String semilla = '';
  int growDays = 30;
  int varBefore = 0, varAfter = 0;

  await showDialog(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          void showErrorSnackBar(String message) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }

          return AlertDialog(
            title: const Text('Agregar tarea'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: tipo,
                      items:
                          tiposDisponibles
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          tipo = v;
                          // Limpio campos al cambiar tipo
                          descripcion = '';
                          semilla = '';
                          growDays = 30;
                          varBefore = 0;
                          varAfter = 0;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Tipo de tarea',
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (tipo == 'Regar' || tipo == 'Recordatorio')
                      TextFormField(
                        decoration: InputDecoration(
                          labelText:
                              tipo == 'Regar' ? 'Tipo de riego' : 'Texto',
                        ),
                        onSaved: (v) => descripcion = v!.trim(),
                        validator:
                            (v) => v == null || v.isEmpty ? 'Requerido' : null,
                      ),
                    if (tipo == 'Sembrar') ...[
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Nombre semilla',
                        ),
                        onSaved: (v) => semilla = v!.trim(),
                        validator:
                            (v) => v == null || v.isEmpty ? 'Requerido' : null,
                      ),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Días de crecimiento',
                        ),
                        keyboardType: TextInputType.number,
                        initialValue: growDays.toString(),
                        onSaved: (v) => growDays = int.tryParse(v ?? '') ?? 30,
                      ),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Variación antes',
                        ),
                        keyboardType: TextInputType.number,
                        initialValue: varBefore.toString(),
                        onSaved: (v) => varBefore = int.tryParse(v ?? '') ?? 0,
                      ),
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Variación después',
                        ),
                        keyboardType: TextInputType.number,
                        initialValue: varAfter.toString(),
                        onSaved: (v) => varAfter = int.tryParse(v ?? '') ?? 0,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text('Hora: ${hora.format(context)}'),
                        const SizedBox(width: 10),
                        TextButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: hora,
                            );
                            // Check if context is still mounted before using it
                            if (picked != null && context.mounted) {
                              setState(() {
                                hora = picked;
                              });
                            }
                          },
                          child: const Text('Cambiar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  formKey.currentState?.save();

                  final fecha = DateTime(
                    selectedDay.year,
                    selectedDay.month,
                    selectedDay.day,
                    hora.hour,
                    hora.minute,
                  );

                  if (fecha.isBefore(DateTime.now())) {
                    showErrorSnackBar('La hora no puede ser pasada');
                    return;
                  }

                  // Validación extra: solo permitir tipos válidos
                  if (!tiposDisponibles.contains(tipo)) {
                    showErrorSnackBar('Tipo de tarea no permitido');
                    return;
                  }

                  Task newTask;
                  if (tipo == 'Regar') {
                    newTask = Task(
                      type: 'robot',
                      title: descripcion,
                      time: fecha,
                    );
                  } else if (tipo == 'Sembrar') {
                    newTask = Task(
                      type: 'robot',
                      title: semilla,
                      time: fecha,
                      durationDays: growDays,
                      variationBefore: varBefore,
                      variationAfter: varAfter,
                    );
                  } else {
                    newTask = Task(
                      type: 'usuario',
                      title: descripcion,
                      time: fecha,
                    );
                  }

                  await TaskStorage.addTask(newTask);

                  // Check if context is still mounted before calling callback and closing
                  if (context.mounted) {
                    onTaskAdded();
                    Navigator.pop(context);
                  }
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
