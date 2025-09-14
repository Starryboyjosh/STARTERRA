import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';
import '../config/config_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backgroundImage, fit: BoxFit.cover),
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
                padding: const EdgeInsets.all(32),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'PROGRAMAR CICLOS',
                        style: TextStyle(
                          fontFamily: 'Century_Gothic',
                          fontSize: 48,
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
                      const SizedBox(height: 32),
                      Card(
                        color: Colors.black.withOpacity(0.7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 8,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              SizedBox(
                                width: 600,
                                height: 480,
                                child: TableCalendar(
                                  locale: 'es_ES',
                                  firstDay: DateTime.utc(2020, 1, 1),
                                  lastDay: DateTime.utc(2030, 12, 31),
                                  focusedDay: _focusedDay,
                                  selectedDayPredicate:
                                      (day) =>
                                          _selectedDay != null &&
                                          day.year == _selectedDay!.year &&
                                          day.month == _selectedDay!.month &&
                                          day.day == _selectedDay!.day,
                                  onDaySelected: (selectedDay, focusedDay) {
                                    setState(() {
                                      _selectedDay = selectedDay;
                                      _focusedDay = focusedDay;
                                    });
                                  },
                                  calendarStyle: CalendarStyle(
                                    todayDecoration: BoxDecoration(
                                      color: Colors.tealAccent.shade100
                                          .withOpacity(0.7),
                                      shape: BoxShape.circle,
                                    ),
                                    selectedDecoration: BoxDecoration(
                                      color: Colors.teal.shade700,
                                      shape: BoxShape.circle,
                                    ),
                                    weekendTextStyle: const TextStyle(
                                      color: Colors.tealAccent,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    defaultTextStyle: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    outsideTextStyle: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 16,
                                    ),
                                  ),
                                  headerStyle: HeaderStyle(
                                    formatButtonVisible: false,
                                    titleCentered: true,
                                    titleTextStyle: TextStyle(
                                      fontFamily: 'Century_Gothic',
                                      fontSize: 24,
                                      color: Colors.tealAccent.shade100,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    leftChevronIcon: Icon(
                                      Icons.chevron_left,
                                      color: Colors.tealAccent.shade100,
                                      size: 24,
                                    ),
                                    rightChevronIcon: Icon(
                                      Icons.chevron_right,
                                      color: Colors.tealAccent.shade100,
                                      size: 24,
                                    ),
                                  ),
                                  daysOfWeekStyle: DaysOfWeekStyle(
                                    weekdayStyle: TextStyle(
                                      color: Colors.tealAccent.shade100,
                                      fontSize: 20,
                                      fontFamily: 'Century_Gothic',
                                      fontWeight: FontWeight.bold,
                                    ),
                                    weekendStyle: TextStyle(
                                      color: Colors.orangeAccent.shade100,
                                      fontSize: 20,
                                      fontFamily: 'Century_Gothic',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  calendarBuilders: CalendarBuilders(
                                    markerBuilder: (context, date, events) {
                                      if (_getEventsForDay(date).isNotEmpty) {
                                        return Positioned(
                                          bottom: 1,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: Colors.tealAccent.shade100,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        );
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: config.accentColor,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  elevation: 8,
                                  minimumSize: Size(
                                    56 * config.fontScale,
                                    56 * config.fontScale,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20 * config.fontScale,
                                    vertical: 12 * config.fontScale,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.settings,
                                  size: 28 * config.fontScale,
                                ),
                                label: Text(
                                  'Configuración',
                                  style: TextStyle(
                                    fontSize: 18 * config.fontScale,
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
