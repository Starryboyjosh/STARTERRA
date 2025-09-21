// lib/models/task.dart

import 'package:hive/hive.dart';

part 'task.g.dart';

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  final String type;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final DateTime time; // 'time' es un mejor nombre que 'date' si incluye la hora

  @HiveField(3)
  final int? durationDays;

  @HiveField(4)
  final int? variationBefore;

  @HiveField(5)
  final int? variationAfter;

  @HiveField(6) // <-- CAMBIO IMPORTANTE: Campo añadido para las coordenadas
  final Map<String, dynamic> details;

  Task({
    required this.type,
    required this.title,
    required this.time,
    this.durationDays,
    this.variationBefore,
    this.variationAfter,
    this.details = const {}, // Valor por defecto
  });

  bool get isRobotTask => type.toLowerCase() == 'robot';
  bool get isUserTask =>
      type.toLowerCase() == 'usuario'; // Corregido a 'usuario'
}
