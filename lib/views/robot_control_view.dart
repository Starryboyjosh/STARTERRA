import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/mqtt_service.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';

class ManualControlView extends StatefulWidget {
  const ManualControlView({super.key});

  @override
  State<ManualControlView> createState() => _ManualControlViewState();
}

class _ManualControlViewState extends State<ManualControlView>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late MqttService mqttService;

  String _movimiento = 'Quieto';
  String _terrainMode = 'soft';
  bool _taladroActivo = false;
  bool _compartimentoAbierto = false;
  final FocusNode _focusNode = FocusNode();

  bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows;

  Offset _joystickOffset = Offset.zero;
  static const double _joystickRadius = 140;
  static const double _knobRadius = 50;

  final Map<String, Map<String, dynamic>> _terrainModes = {
    'soft': {
      'maxSpeed': 400,
      'color': Colors.green,
      'icon': Icons.terrain,
      'label': 'SOFT',
      'description': 'Suave y preciso',
    },
    'rough': {
      'maxSpeed': 600,
      'color': Colors.orange,
      'icon': Icons.landscape,
      'label': 'ROUGH',
      'description': 'Potencia balanceada',
    },
    'ultra': {
      'maxSpeed': 800,
      'color': Colors.red,
      'icon': Icons.bolt,
      'label': 'ULTRA',
      'description': 'Máxima potencia',
    },
  };

  @override
  void initState() {
    super.initState();
    mqttService = Provider.of<MqttService>(context, listen: false);
    if (mqttService.connectionState.value != MqttConnectionState.connected) {
      mqttService.connect();
    }
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    if (_isDesktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
  }

  void _onLoadingFinish() {
    setState(() {
      _loading = false;
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _focusNode.dispose();
    mqttService.sendVelocityCommand(0.0, 0.0);
    super.dispose();
  }

  void _handleKey(KeyEvent event) {
    if (!_isDesktop) return;
    String newMov = _movimiento;

    if (event is KeyDownEvent) {
      switch (event.logicalKey.keyLabel.toLowerCase()) {
        case 'w':
          newMov = 'Avanzando';
          break;
        case 'a':
          newMov = 'Izquierda';
          break;
        case 's':
          newMov = 'Retrocediendo';
          break;
        case 'd':
          newMov = 'Derecha';
          break;
        case '1':
          _setTerrainMode('soft');
          return;
        case '2':
          _setTerrainMode('rough');
          return;
        case '3':
          _setTerrainMode('ultra');
          return;
      }
    } else if (event is KeyUpEvent) {
      final key = event.logicalKey.keyLabel.toLowerCase();
      if (['w', 'a', 's', 'd'].contains(key)) {
        newMov = 'Quieto';
      }
    }

    if (newMov != _movimiento) {
      _setMovimiento(newMov);
    }
  }

  void _setTerrainMode(String mode) {
    if (_terrainModes.containsKey(mode)) {
      setState(() => _terrainMode = mode);
      mqttService.sendTerrainMode(mode);
      debugPrint('Terrain mode changed to: $mode');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Modo: ${_terrainModes[mode]!['label']} - ${_terrainModes[mode]!['description']}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: _terrainModes[mode]!['color'],
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _setMovimiento(String mov) {
    setState(() => _movimiento = mov);
    double linear = 0.0;
    double angular = 0.0;

    switch (mov.toLowerCase()) {
      case 'avanzando':
        linear = 1.0;
        break;
      case 'retrocediendo':
        linear = -1.0;
        break;
      case 'izquierda':
        angular = 1.0; // Corrected: Positive angular for left turn
        break;
      case 'derecha':
        angular = -1.0; // Corrected: Negative angular for right turn
        break;
      default:
        linear = 0.0;
        angular = 0.0;
    }
    mqttService.sendVelocityCommand(linear, angular);
    debugPrint('Movement: $mov (L:$linear, A:$angular)');
  }

  void _toggleTaladro() {
    setState(() => _taladroActivo = !_taladroActivo);
    mqttService.sendExecuteCommand('toggle_drill');
  }

  void _abrirCompartimento() {
    setState(() => _compartimentoAbierto = true);
    mqttService.sendExecuteCommand('open_compartment');
  }

  void _cerrarCompartimento() {
    setState(() => _compartimentoAbierto = false);
    mqttService.sendExecuteCommand('close_compartment');
  }

  void _onJoystickChanged(Offset offset) {
    setState(() => _joystickOffset = offset);

    const deadband = 15.0;
    if (offset.distance < deadband) {
      _setMovimientoVelocity(0.0, 0.0);
      return;
    }

    final maxDistance = _joystickRadius - _knobRadius;
    // Invert X for intuitive angular control
    final normalizedX = offset.dx / maxDistance;
    // Invert Y for intuitive linear control
    final normalizedY = -offset.dy / maxDistance;

    final magnitude = offset.distance / maxDistance;
    double linear = normalizedY;
    double angular = normalizedX;

    if (magnitude > 1.0) {
      linear /= magnitude;
      angular /= magnitude;
    }

    _setMovimientoVelocity(linear, angular);
  }

  void _setMovimientoVelocity(double linear, double angular) {
    String mov;
    if (linear.abs() < 0.1 && angular.abs() < 0.1) {
      mov = 'Quieto';
    } else if (linear > 0.3 && angular.abs() < 0.3) {
      mov = 'Avanzando';
    } else if (linear < -0.3 && angular.abs() < 0.3) {
      mov = 'Retrocediendo';
    } else if (angular > 0.3 && linear.abs() < 0.3) {
      mov = 'Izquierda';
    } else if (angular < -0.3 && linear.abs() < 0.3) {
      mov = 'Derecha';
    } else {
      mov = 'Movimiento Mixto';
    }

    if (mounted) {
      setState(() => _movimiento = mov);
    }
    mqttService.sendVelocityCommand(linear, angular);
  }

  void _onJoystickEnd() {
    setState(() => _joystickOffset = Offset.zero);
    _setMovimientoVelocity(0.0, 0.0);
  }

  Widget _controlButton(IconData icon, String label, AppConfig config) {
    final isActive = _movimiento == label;
    return ElevatedButton(
      onPressed: () => _setMovimiento(label),
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isActive ? config.accentColor : Colors.black.withValues(alpha: 0.7),
        foregroundColor: config.textColor,
        minimumSize: Size(120 * config.fontScale, 120 * config.fontScale),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side:
              isActive
                  ? BorderSide(color: config.textColor, width: 3)
                  : BorderSide.none,
        ),
        elevation: isActive ? 15 : 10,
      ),
      child: Icon(icon, size: 54 * config.fontScale, color: config.textColor),
    );
  }

  Widget _buildTerrainModeSelector(AppConfig config) {
    return Container(
      padding: EdgeInsets.all(16 * config.fontScale),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _terrainModes[_terrainMode]!['color'],
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: _terrainModes[_terrainMode]!['color'].withOpacity(0.4),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.settings_suggest,
                color: config.textColor,
                size: 24 * config.fontScale,
              ),
              SizedBox(width: 8 * config.fontScale),
              Text(
                'MODO DE TERRENO',
                style: TextStyle(
                  fontSize: 20 * config.fontScale,
                  fontWeight: FontWeight.bold,
                  color: config.textColor,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          SizedBox(height: 16 * config.fontScale),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children:
                _terrainModes.entries.map((entry) {
                  final mode = entry.key;
                  final modeConfig = entry.value;
                  final isActive = _terrainMode == mode;

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4 * config.fontScale,
                      ),
                      child: ElevatedButton(
                        onPressed: () => _setTerrainMode(mode),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isActive
                                  ? modeConfig['color']
                                  : Colors.grey.shade800,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            vertical: 16 * config.fontScale,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side:
                                isActive
                                    ? const BorderSide(
                                      color: Colors.white,
                                      width: 3,
                                    )
                                    : BorderSide.none,
                          ),
                          elevation: isActive ? 12 : 4,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              modeConfig['icon'],
                              size: 36 * config.fontScale,
                              color: Colors.white,
                            ),
                            SizedBox(height: 8 * config.fontScale),
                            Text(
                              modeConfig['label'],
                              style: TextStyle(
                                fontSize: 16 * config.fontScale,
                                fontWeight:
                                    isActive
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                              ),
                            ),
                            SizedBox(height: 4 * config.fontScale),
                            Text(
                              '${modeConfig['maxSpeed']}',
                              style: TextStyle(
                                fontSize: 12 * config.fontScale,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
          SizedBox(height: 12 * config.fontScale),
          Container(
            padding: EdgeInsets.all(8 * config.fontScale),
            decoration: BoxDecoration(
              color: _terrainModes[_terrainMode]!['color'].withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _terrainModes[_terrainMode]!['description'],
              style: TextStyle(
                fontSize: 14 * config.fontScale,
                color: config.textColor,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoystick(AppConfig config) {
    return GestureDetector(
      onPanUpdate: (details) {
        final local =
            details.localPosition - Offset(_joystickRadius, _joystickRadius);
        final distance = local.distance;
        final maxDistance = _joystickRadius - _knobRadius;
        Offset clamped = local;
        if (distance > maxDistance) {
          clamped = Offset.fromDirection(local.direction, maxDistance);
        }
        _onJoystickChanged(clamped);
      },
      onPanEnd: (_) => _onJoystickEnd(),
      child: SizedBox(
        width: _joystickRadius * 2,
        height: _joystickRadius * 2,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: _joystickRadius * 2,
              height: _joystickRadius * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    config.accentColor.withValues(alpha: 0.7),
                    Colors.teal.shade700.withValues(alpha: 0.7),
                    Colors.black.withValues(alpha: 0.7),
                  ],
                  center: Alignment.center,
                  radius: 0.95,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
                border: Border.all(color: config.accentColor, width: 4),
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Icon(
                      Icons.arrow_upward,
                      color: config.textColor,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Icon(
                      Icons.arrow_downward,
                      color: config.textColor,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.arrow_back,
                      color: config.textColor,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      Icons.arrow_forward,
                      color: config.textColor,
                      size: 60 * config.fontScale,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: _joystickRadius + _joystickOffset.dx - _knobRadius,
              top: _joystickRadius + _joystickOffset.dy - _knobRadius,
              child: Container(
                width: _knobRadius * 2,
                height: _knobRadius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.white, config.accentColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.teal.shade900.withValues(alpha: 0.5),
                      blurRadius: 12,
                      offset: const Offset(2, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final isDark = config.darkMode;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    if (_loading) {
      return ControlLoadingScreen(onFinish: _onLoadingFinish);
    }

    final accent = config.accentColor;
    final fontScale = config.fontScale;
    final textColor = config.textColor;

    final content = FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: EdgeInsets.all(18 * fontScale),
        child: ListView(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Menú Principal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: textColor,
                  ),
                ),
                ValueListenableBuilder<MqttConnectionState>(
                  valueListenable: mqttService.connectionState,
                  builder: (context, state, child) {
                    return Container(
                      padding: EdgeInsets.all(8 * fontScale),
                      decoration: BoxDecoration(
                        color:
                            state == MqttConnectionState.connected
                                ? Colors.green.withValues(alpha: 0.3)
                                : Colors.orange.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              state == MqttConnectionState.connected
                                  ? Colors.greenAccent
                                  : Colors.orangeAccent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            state == MqttConnectionState.connected
                                ? Icons.check_circle
                                : Icons.sync,
                            color:
                                state == MqttConnectionState.connected
                                    ? Colors.greenAccent
                                    : Colors.orangeAccent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            state.name.toUpperCase(),
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14 * fontScale,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
            SizedBox(height: 12 * fontScale),
            Text(
              'CONTROL MANUAL',
              style: TextStyle(
                fontFamily: 'Century_Gothic',
                fontSize: 44 * fontScale,
                fontWeight: FontWeight.bold,
                color: accent,
                shadows: [
                  Shadow(
                    blurRadius: 12,
                    color: Colors.black.withValues(alpha: 0.7),
                    offset: const Offset(2, 4),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18 * fontScale),
            _buildTerrainModeSelector(config),
            SizedBox(height: 18 * fontScale),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Text(
                        _movimiento == 'Quieto'
                            ? 'Robot detenido'
                            : 'Movimiento: $_movimiento',
                        style: TextStyle(
                          fontSize: 20 * fontScale,
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 10 * fontScale),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: EdgeInsets.all(12 * fontScale),
                        child: Column(
                          children: [
                            _controlButton(
                              Icons.arrow_upward,
                              'Avanzando',
                              config,
                            ),
                            SizedBox(height: 8 * fontScale),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _controlButton(
                                  Icons.arrow_back,
                                  'Izquierda',
                                  config,
                                ),
                                SizedBox(width: 8 * fontScale),
                                _controlButton(Icons.stop, 'Quieto', config),
                                SizedBox(width: 8 * fontScale),
                                _controlButton(
                                  Icons.arrow_forward,
                                  'Derecha',
                                  config,
                                ),
                              ],
                            ),
                            SizedBox(height: 8 * fontScale),
                            _controlButton(
                              Icons.arrow_downward,
                              'Retrocediendo',
                              config,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 24 * fontScale),
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Text(
                        'Joystick Analógico',
                        style: TextStyle(
                          fontSize: 22 * fontScale,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 12 * fontScale),
                      _buildJoystick(config),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18 * fontScale),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _toggleTaladro,
                  icon: Icon(
                    _taladroActivo ? Icons.build : Icons.build_circle,
                    size: 28 * fontScale,
                  ),
                  label: Text(
                    _taladroActivo ? 'Apagar Taladro' : 'Encender Taladro',
                    style: TextStyle(fontSize: 18 * fontScale),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        _taladroActivo ? Colors.red.shade700 : accent,
                    foregroundColor: textColor,
                    minimumSize: Size(140 * fontScale, 44 * fontScale),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 8,
                  ),
                ),
                SizedBox(width: 18 * fontScale),
                ElevatedButton.icon(
                  onPressed: () {
                    if (_compartimentoAbierto) {
                      _cerrarCompartimento();
                    } else {
                      _abrirCompartimento();
                    }
                  },
                  icon: Icon(
                    _compartimentoAbierto ? Icons.lock_open : Icons.lock,
                    size: 28 * fontScale,
                  ),
                  label: Text(
                    _compartimentoAbierto
                        ? 'Cerrar Compartimento'
                        : 'Abrir Compartimento',
                    style: TextStyle(fontSize: 18 * fontScale),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: textColor,
                    minimumSize: Size(140 * fontScale, 44 * fontScale),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backgroundImage, fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.5)),
          _isDesktop
              ? Focus(
                focusNode: _focusNode,
                autofocus: true,
                onKeyEvent: (node, event) {
                  _handleKey(event);
                  return KeyEventResult.handled;
                },
                child: content,
              )
              : content,
        ],
      ),
    );
  }
}

// Keep your existing ControlLoadingScreen class
class ControlLoadingScreen extends StatefulWidget {
  final VoidCallback onFinish;
  const ControlLoadingScreen({super.key, required this.onFinish});

  @override
  State<ControlLoadingScreen> createState() => _ControlLoadingScreenState();
}

class _ControlLoadingScreenState extends State<ControlLoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _simulateLoading();
  }

  Future<void> _simulateLoading() async {
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 12));
      if (mounted) {
        setState(() => _progress = i / 100);
      }
    }
    widget.onFinish();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal.shade900,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Conectando con STARTERRA...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 300,
              child: LinearProgressIndicator(
                value: _progress,
                backgroundColor: Colors.teal.shade800,
                color: Colors.greenAccent,
                minHeight: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
