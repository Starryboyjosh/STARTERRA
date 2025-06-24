enum TaskType { plantar, regar, cosechar }

class Task {
  final TaskType tipo;
  final DateTime fechaHora;
  final String? planta;
  final Duration? tiempoCrecimiento;
  final int? notificationId;
  final int? cosechaNotificationId;

  Task({
    required this.tipo,
    required this.fechaHora,
    this.planta,
    this.tiempoCrecimiento,
    this.notificationId,
    this.cosechaNotificationId,
  });

  DateTime? get fechaCosechaEsperada {
    if (tipo == TaskType.plantar && tiempoCrecimiento != null) {
      return fechaHora.add(tiempoCrecimiento!);
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'tipo': tipo.index,
    'fechaHora': fechaHora.toIso8601String(),
    'planta': planta,
    'tiempoCrecimiento': tiempoCrecimiento?.inDays,
    'notificationId': notificationId,
    'cosechaNotificationId': cosechaNotificationId,
  };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
    tipo: TaskType.values[j['tipo']],
    fechaHora: DateTime.parse(j['fechaHora']),
    planta: j['planta'],
    tiempoCrecimiento:
        j['tiempoCrecimiento'] != null
            ? Duration(days: j['tiempoCrecimiento'])
            : null,
    notificationId: j['notificationId'],
    cosechaNotificationId: j['cosechaNotificationId'],
  );
}
