import 'package:hive/hive.dart';

part 'task.g.dart'; // Necesario para que Hive genere el adaptador

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  final String type;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final DateTime time;

  @HiveField(3)
  final int? durationDays;

  @HiveField(4)
  final int? variationBefore;

  @HiveField(5)
  final int? variationAfter;

  Task({
    required this.type,
    required this.title,
    required this.time,
    this.durationDays,
    this.variationBefore,
    this.variationAfter,
  });

  // Nuevo getter para saber si es tarea de robot
  bool get isRobotTask => type.toLowerCase() == 'robot';

  // Nuevo getter para saber si es tarea de usuario
  bool get isUserTask => type.toLowerCase() == 'usuario';
}
