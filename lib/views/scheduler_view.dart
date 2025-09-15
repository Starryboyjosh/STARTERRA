import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';
import 'settings_view.dart';

class SchedulerView extends StatefulWidget {
  const SchedulerView({super.key});

  @override
  State<SchedulerView> createState() => _SchedulerViewState();
}

class _SchedulerViewState extends State<SchedulerView>
    with SingleTickerProviderStateMixin {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final Map<DateTime, List<Map<String, dynamic>>> _events = {};
  final TextEditingController _eventController = TextEditingController();
  TimeOfDay? _selectedTime;
  String _selectedType = 'Siembra';
  String _selectedOwner = 'Robot';
  String _calendarShape = 'Rectangular'; // Solo rectangular y cuadrado
  final List<String> _calendarShapes = ['Rectangular', 'Cuadrado'];

  final List<String> _types = [
    'Siembra',
    'Riego',
    'Fertilización',
    'Cosecha',
    'Otro',
  ];
  final List<String> _owners = ['Robot', 'Usuario'];

  bool _loading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  late final Box<Task> taskBox;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        _loading = false;
      });
    });

    taskBox = Hive.box<Task>('tasksBox');

    // Cargar tareas guardadas
    for (var task in taskBox.values) {
      final dayKey = DateTime(task.time.year, task.time.month, task.time.day);
      if (_events[dayKey] == null) _events[dayKey] = [];
      _events[dayKey]!.add({
        'event': task.title,
        'time': TimeOfDay(hour: task.time.hour, minute: task.time.minute),
        'type': task.type,
        'owner': task.isRobotTask ? 'Robot' : 'Usuario',
      });
    }
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    return _events[DateTime(day.year, day.month, day.day)] ?? [];
  }

  void _addEvent(String event, TimeOfDay? time, String type, String owner) {
    final dayKey = DateTime(
      _selectedDay!.year,
      _selectedDay!.month,
      _selectedDay!.day,
    );
    setState(() {
      if (_events[dayKey] == null) {
        _events[dayKey] = [];
      }
      _events[dayKey]!.add({
        'event': event,
        'time': time,
        'type': type,
        'owner': owner,
      });

      final dateTime = DateTime(
        _selectedDay!.year,
        _selectedDay!.month,
        _selectedDay!.day,
        time!.hour,
        time.minute,
      );
      taskBox.add(Task(title: event, type: type, time: dateTime));
    });

    _eventController.clear();
    _selectedTime = null;
    _selectedType = _types[0];
    _selectedOwner = _owners[0];
  }

  void _removeEvent(DateTime day, int index) {
    final dayKey = DateTime(day.year, day.month, day.day);

    setState(() {
      final event = _events[dayKey]![index];

      // Eliminar de Hive
      final taskToDelete = taskBox.values.firstWhere(
        (t) =>
            t.title == event['event'] &&
            t.type == event['type'] &&
            t.time.hour == (event['time'] as TimeOfDay).hour &&
            t.time.minute == (event['time'] as TimeOfDay).minute,
      );
      taskToDelete.delete();

      _events[dayKey]?.removeAt(index);
      if (_events[dayKey]?.isEmpty ?? false) {
        _events.remove(dayKey);
      }
    });
  }

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _showError(String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Colors.teal.shade50,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            content: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 24.0,
                horizontal: 8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.teal.shade700,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Century_Gothic',
                      fontSize: 28,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontFamily: 'Century_Gothic',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Aceptar'),
                ),
              ),
            ],
          ),
    );
  }

  bool _isInPast(DateTime date, TimeOfDay? time) {
    if (date == null || time == null) return false;
    final now = DateTime.now();
    final selectedDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    return selectedDateTime.isBefore(now);
  }

  @override
  void dispose() {
    _eventController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // Helper para obtener los días del mes
  List<DateTime> _daysInMonth(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    return List.generate(
      lastDay.day,
      (i) => DateTime(month.year, month.month, i + 1),
    );
  }

  // Helper para obtener el nombre del mes
  String _monthName(int month) {
    const names = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return names[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final fontScale = config.fontScale;

    // Elimina calendarSize
    double calendarWidth = 175 * fontScale; // la mitad de 350
    double calendarHeight = 160 * fontScale; // la mitad de 320
    BorderRadiusGeometry? calendarBorderRadius = BorderRadius.circular(24);

    final days = _daysInMonth(_focusedDay);
    final firstWeekday = days.first.weekday % 7; // 0=Domingo, 6=Sábado

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            Theme.of(context).brightness == Brightness.dark
                ? 'lib/assets/osc.jpeg'
                : 'lib/assets/fond.jpeg',
            fit: BoxFit.cover,
          ),
          Container(color: Colors.black.withOpacity(0.5)),
          if (_loading)
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Card(
                      elevation: 16,
                      color: Colors.teal.shade900.withOpacity(0.85),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(32),
                        side: BorderSide(
                          color: config.accentColor.withOpacity(0.7),
                          width: 4,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month,
                              size: 100,
                              color: config.accentColor,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Calendario',
                              style: TextStyle(
                                fontFamily: 'Century_Gothic',
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.tealAccent.shade100,
                              ),
                            ),
                            const SizedBox(height: 24),
                            CircularProgressIndicator(
                              color: config.accentColor,
                              backgroundColor: Colors.teal.shade800,
                              strokeWidth: 6,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Cargando calendario...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontFamily: 'Century_Gothic',
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_loading)
            Center(
              child: Padding(
                padding: EdgeInsets.all(32 * fontScale),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'PROGRAMAR CICLOS',
                        style: TextStyle(
                          fontSize: 48 * fontScale,
                          fontWeight: FontWeight.bold,
                          color: Colors.tealAccent.shade100,
                          shadows: [
                            Shadow(
                              blurRadius: 10,
                              color: Colors.black.withOpacity(0.6),
                              offset: const Offset(2, 4),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 8 * fontScale),
                      // Botón de configuración arriba del calendario
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: config.accentColor,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            elevation: 8,
                            minimumSize: Size(56 * fontScale, 56 * fontScale),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20 * fontScale,
                              vertical: 12 * fontScale,
                            ),
                          ),
                          icon: Icon(Icons.settings, size: 28 * fontScale),
                          label: Text(
                            'Configuración',
                            style: TextStyle(
                              fontSize: 18 * fontScale,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Century_Gothic',
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SettingsView(),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: 8 * fontScale),
                      Card(
                        color: Colors.black.withOpacity(0.7),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              calendarBorderRadius ?? BorderRadius.circular(24),
                        ),
                        elevation: 8,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 8 * fontScale,
                            horizontal: 16 * fontScale,
                          ),
                          child: Column(
                            children: [
                              AspectRatio(
                                aspectRatio: 7 / 2.5, // más compacto
                                child: Container(
                                  width: calendarWidth,
                                  height: calendarHeight,
                                  decoration: BoxDecoration(
                                    borderRadius: calendarBorderRadius,
                                    color: Colors.transparent,
                                  ),
                                  child: Column(
                                    children: [
                                      // Mes y navegación
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              Icons.chevron_left,
                                              color: config.accentColor,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _focusedDay = DateTime(
                                                  _focusedDay.year,
                                                  _focusedDay.month - 1,
                                                  1,
                                                );
                                              });
                                            },
                                          ),
                                          Text(
                                            '${_monthName(_focusedDay.month)} ${_focusedDay.year}',
                                            style: TextStyle(
                                              fontSize: 22 * fontScale,
                                              color: config.accentColor,
                                              fontWeight: FontWeight.bold,
                                              fontFamily: 'Century_Gothic',
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.chevron_right,
                                              color: config.accentColor,
                                            ),
                                            onPressed: () {
                                              setState(() {
                                                _focusedDay = DateTime(
                                                  _focusedDay.year,
                                                  _focusedDay.month + 1,
                                                  1,
                                                );
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 8 * fontScale),
                                      // Días de la semana
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          for (final d in [
                                            'Dom',
                                            'Lun',
                                            'Mar',
                                            'Mié',
                                            'Jue',
                                            'Vie',
                                            'Sáb',
                                          ])
                                            Expanded(
                                              child: Container(
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 2,
                                                    ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withOpacity(0.5),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    d,
                                                    style: TextStyle(
                                                      color:
                                                          d == 'Dom'
                                                              ? Colors
                                                                  .orangeAccent
                                                                  .shade100
                                                              : Colors
                                                                  .tealAccent
                                                                  .shade100,
                                                      fontSize: 18 * fontScale,
                                                      fontFamily:
                                                          'Century_Gothic',
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      SizedBox(height: 8 * fontScale),
                                      // Días del mes
                                      Expanded(
                                        child: GridView.builder(
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 7,
                                                childAspectRatio:
                                                    4.0, // cuadros mucho más pequeños
                                                mainAxisSpacing: 2,
                                                crossAxisSpacing: 2,
                                              ),
                                          itemCount: days.length + firstWeekday,
                                          itemBuilder: (context, idx) {
                                            if (idx < firstWeekday) {
                                              return const SizedBox.shrink();
                                            }
                                            final day =
                                                days[idx - firstWeekday];
                                            final isSelected =
                                                _selectedDay != null &&
                                                day.year ==
                                                    _selectedDay!.year &&
                                                day.month ==
                                                    _selectedDay!.month &&
                                                day.day == _selectedDay!.day;
                                            final hasEvent =
                                                _getEventsForDay(
                                                  day,
                                                ).isNotEmpty;
                                            return GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  _selectedDay = day;
                                                });
                                              },
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color:
                                                      isSelected
                                                          ? config.accentColor
                                                          : hasEvent
                                                          ? Colors
                                                              .tealAccent
                                                              .shade100
                                                              .withOpacity(0.7)
                                                          : Colors.black
                                                              .withOpacity(0.3),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border:
                                                      isSelected
                                                          ? Border.all(
                                                            color:
                                                                Colors
                                                                    .tealAccent
                                                                    .shade100,
                                                            width: 2,
                                                          )
                                                          : null,
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    '${day.day}',
                                                    style: TextStyle(
                                                      color:
                                                          isSelected
                                                              ? Colors.black
                                                              : Colors.white,
                                                      fontSize: 18 * fontScale,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_selectedDay != null) ...[
                                Text(
                                  'Eventos para ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}',
                                  style: TextStyle(
                                    fontFamily: 'Century_Gothic',
                                    fontSize: 20,
                                    color: Colors.tealAccent.shade100,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ..._getEventsForDay(
                                  _selectedDay!,
                                ).asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final event = entry.value;
                                  return ListTile(
                                    title: Text(
                                      '${event['event']}'
                                      '${event['time'] != null ? ' - ${event['time'].format(context)}' : ''}'
                                      ' (${event['type']}, ${event['owner']})',
                                      style: TextStyle(
                                        color:
                                            event['owner'] == 'Robot'
                                                ? Colors.tealAccent.shade100
                                                : Colors.orangeAccent.shade100,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed:
                                          () =>
                                              _removeEvent(_selectedDay!, idx),
                                    ),
                                  );
                                }),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _eventController,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Agregar evento',
                                          hintStyle: TextStyle(
                                            color: Colors.tealAccent.shade100,
                                          ),
                                          enabledBorder: UnderlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.tealAccent.shade100,
                                            ),
                                          ),
                                          focusedBorder: UnderlineInputBorder(
                                            borderSide: BorderSide(
                                              color: Colors.teal.shade700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.access_time,
                                        color: Colors.tealAccent.shade100,
                                      ),
                                      onPressed: () => _pickTime(context),
                                      tooltip:
                                          _selectedTime == null
                                              ? 'Seleccionar hora'
                                              : 'Hora: ${_selectedTime!.format(context)}',
                                    ),
                                    DropdownButton<String>(
                                      value: _selectedType,
                                      dropdownColor: Colors.black87,
                                      style: TextStyle(
                                        color: Colors.tealAccent.shade100,
                                        fontFamily: 'Century_Gothic',
                                      ),
                                      underline: Container(),
                                      items:
                                          _types
                                              .map(
                                                (type) => DropdownMenuItem(
                                                  value: type,
                                                  child: Text(type),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedType = value!;
                                        });
                                      },
                                    ),
                                    DropdownButton<String>(
                                      value: _selectedOwner,
                                      dropdownColor: Colors.black87,
                                      style: TextStyle(
                                        color: Colors.tealAccent.shade100,
                                        fontFamily: 'Century_Gothic',
                                      ),
                                      underline: Container(),
                                      items:
                                          _owners
                                              .map(
                                                (owner) => DropdownMenuItem(
                                                  value: owner,
                                                  child: Text(owner),
                                                ),
                                              )
                                              .toList(),
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedOwner = value!;
                                        });
                                      },
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.add_circle,
                                        color: Colors.tealAccent.shade100,
                                      ),
                                      onPressed: () {
                                        if (_eventController.text
                                            .trim()
                                            .isEmpty) {
                                          _showError(
                                            'Es necesario llenar el espacio de evento.',
                                          );
                                          return;
                                        }
                                        if (_selectedDay == null) {
                                          _showError(
                                            'Selecciona un día en el calendario.',
                                          );
                                          return;
                                        }
                                        if (_selectedTime == null) {
                                          _showError(
                                            'Selecciona una hora para la tarea.',
                                          );
                                          return;
                                        }
                                        if (_isInPast(
                                          _selectedDay!,
                                          _selectedTime,
                                        )) {
                                          _showError(
                                            'No es posible agregar tareas en el pasado.',
                                          );
                                          return;
                                        }
                                        _addEvent(
                                          _eventController.text.trim(),
                                          _selectedTime,
                                          _selectedType,
                                          _selectedOwner,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: 40,
            left: 40,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Menú Principal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.tealAccent.shade100,
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontFamily: 'Century_Gothic',
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
