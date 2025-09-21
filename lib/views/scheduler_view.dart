import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';
import 'settings_view.dart';
import 'scheduler/module_add_button.dart';
import 'scheduler/module_task_list.dart';
import 'scheduler/module_utils.dart' hide isSameDay;
import '../services/task_storage.dart';

class SchedulerView extends StatefulWidget {
  const SchedulerView({super.key});

  @override
  State<SchedulerView> createState() => _SchedulerViewState();
}

class _SchedulerViewState extends State<SchedulerView>
    with SingleTickerProviderStateMixin {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _loading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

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
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  List<DateTime> _daysInMonth(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    return List.generate(
      lastDay.day,
      (i) => DateTime(month.year, month.month, i + 1),
    );
  }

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
    double calendarWidth = 175 * fontScale;
    double calendarHeight = 160 * fontScale;
    BorderRadiusGeometry? calendarBorderRadius = BorderRadius.circular(24);

    final days = _daysInMonth(_focusedDay);
    final firstWeekday = days.first.weekday % 7;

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
                                aspectRatio: 7 / 2.5,
                                child: Container(
                                  width: calendarWidth,
                                  height: calendarHeight,
                                  decoration: BoxDecoration(
                                    borderRadius: calendarBorderRadius,
                                    color: Colors.transparent,
                                  ),
                                  child: Column(
                                    children: [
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
                                      Expanded(
                                        child: GridView.builder(
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          gridDelegate:
                                              SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 7,
                                                childAspectRatio: 4.0,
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
                                                isSameDay(day, _selectedDay!);
                                            // --- NUEVO: Verifica si hay tareas para ese día ---
                                            final hasTasks =
                                                TaskStorage.getTasksForDay(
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
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    Text(
                                                      '${day.day}',
                                                      style: TextStyle(
                                                        color:
                                                            isSelected
                                                                ? Colors.black
                                                                : Colors.white,
                                                        fontSize:
                                                            18 * fontScale,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (hasTasks)
                                                      Positioned(
                                                        bottom: 6,
                                                        child: Container(
                                                          width: 10,
                                                          height: 10,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                config
                                                                    .accentColor,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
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
                                SizedBox(
                                  height: 260,
                                  child: TaskList(
                                    day: _selectedDay!,
                                    onRefresh: () => setState(() {}),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                buildAddTaskButton(
                                  context: context,
                                  selectedDay: _selectedDay!,
                                  onTaskAdded: () => setState(() {}),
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
