import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/mqtt_robot_service.dart'; // UPDATED: Using the new MQTT service
import '../config/config_provider.dart';
import '../config/app_config.dart';

// --- Loading Screen and GamepadPainter Widgets ---
// Your original, excellent widgets. No changes were needed here.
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
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat();
    _simulateLoading();
  }

  Future<void> _simulateLoading() async {
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 12));
      if (mounted) setState(() => _progress = i / 100);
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
            SizedBox(
              width: 220,
              height: 160,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) =>
                    CustomPaint(painter: GamepadPainter(_controller.value)),
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: LinearProgressIndicator(
                value: _progress,
                backgroundColor: Colors.teal.shade800,
                color: Colors.greenAccent,
                minHeight: 12,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Conectando con STARTERRA...',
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
    );
  }
}

class GamepadPainter extends CustomPainter {
  final double animationValue;
  GamepadPainter(this.animationValue);
  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()..color = Colors.grey.shade800;
    final accentPaint = Paint()..color = Colors.greenAccent;
    final buttonPaint = Paint()..color = Colors.white;
    final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.3);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width / 2, size.height * 0.85),
            width: 120,
            height: 18),
        shadowPaint);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(size.width / 2, size.height / 2),
                width: 180,
                height: 60),
            const Radius.circular(40)),
        bodyPaint);
    final stickOffset = sin(animationValue * 2 * pi) * 8;
    canvas.drawCircle(
        Offset(size.width / 2 - 45, size.height / 2 + stickOffset),
        12,
        accentPaint);
    canvas.drawCircle(
        Offset(size.width / 2 + 45, size.height / 2 - stickOffset),
        12,
        accentPaint);
    canvas.drawCircle(
        Offset(size.width / 2 + 60, size.height / 2 - 10), 8, buttonPaint);
    canvas.drawCircle(
        Offset(size.width / 2 + 75, size.height / 2 + 5), 8, buttonPaint);
    canvas.drawCircle(
        Offset(size.width / 2 - 60, size.height / 2 - 10), 8, buttonPaint);
    canvas.drawCircle(
        Offset(size.width / 2 - 75, size.height / 2 + 5), 8, buttonPaint);
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(size.width / 2 - 60, size.height / 2 + 15),
            width: 18,
            height: 6),
        accentPaint);
    canvas.drawRect(
        Rect.fromCenter(
            center: Offset(size.width / 2 - 60, size.height / 2 + 15),
            width: 6,
            height: 18),
        accentPaint);
  }

  @override
  bool shouldRepaint(covariant GamepadPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}
// --- End of unchanged widgets ---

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

  // UPDATED: Using MQTTRobotService instead of HttpRobotService
  late MQTTRobotService robotService;

  String _movimiento = 'Quieto';
  bool _compartimentoAbierto = false; // State for the storage button
  final FocusNode _focusNode = FocusNode();

  bool get _isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows);

  // Joystick state
  Offset _joystickOffset = Offset.zero;
  static const double _joystickRadius = 140;
  static const double _knobRadius = 50;

  @override
  void initState() {
    super.initState();
    // UPDATED: Get the MQTT service from Provider
    robotService = Provider.of<MQTTRobotService>(context, listen: false);

    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    if (_isDesktop) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _focusNode.requestFocus());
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
    // Safety feature: send an emergency stop when the user leaves the screen.
    robotService.emergencyStop();
    _fadeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // --- UPDATED: All control functions now use MQTTRobotService ---

  void _handleKey(KeyEvent event) {
    if (!_isDesktop) return;
    String newTargetDirection = '';

    if (event is KeyDownEvent) {
      switch (event.logicalKey.keyLabel.toLowerCase()) {
        case 'w':
          newTargetDirection = 'forward';
          break;
        case 'a':
          newTargetDirection = 'left';
          break;
        case 's':
          newTargetDirection = 'backward';
          break;
        case 'd':
          newTargetDirection = 'right';
          break;
      }
      if (newTargetDirection.isNotEmpty && _movimiento != newTargetDirection) {
        robotService.sendCommand('motors:set_target:$newTargetDirection');
        setState(() => _movimiento = newTargetDirection.toUpperCase());
      }
    } else if (event is KeyUpEvent) {
      final key = event.logicalKey.keyLabel.toLowerCase();
      if (['w', 'a', 's', 'd'].contains(key)) {
        robotService.stop();
        setState(() => _movimiento = 'Quieto');
      }
    }
  }

  void _onJoystickChanged(Offset offset) {
    setState(() => _joystickOffset = offset);
    String newMov = _movimiento;

    if (offset.distance < 15) {
      if (_movimiento != 'Quieto') newMov = 'Quieto';
    } else {
      final angle = offset.direction;
      if (angle >= -pi / 4 && angle < pi / 4) {
        newMov = 'Derecha';
      } else if (angle >= pi / 4 && angle < 3 * pi / 4) {
        newMov = 'Retrocediendo';
      } else if (angle >= -3 * pi / 4 && angle < -pi / 4) {
        newMov = 'Avanzando';
      } else {
        newMov = 'Izquierda';
      }
    }

    if (newMov != _movimiento) {
      switch (newMov) {
        case 'Avanzando':
          robotService.moveForward();
          break;
        case 'Retrocediendo':
          robotService.moveBackward();
          break;
        case 'Izquierda':
          robotService.moveLeft();
          break;
        case 'Derecha':
          robotService.moveRight();
          break;
        default:
          robotService.stop();
      }
      setState(() => _movimiento = newMov);
    }
  }

  void _onJoystickEnd() {
    setState(() => _joystickOffset = Offset.zero);
    if (_movimiento != 'Quieto') {
      robotService.stop();
      setState(() => _movimiento = 'Quieto');
    }
  }

  // --- WIDGETS ---

  // UPDATED: This button now uses the MQTT service convenience methods
  Widget _controlButton(
      IconData icon, String label, String command, AppConfig config) {
    return Listener(
      onPointerDown: (_) {
        switch (command) {
          case 'forward':
            robotService.moveForward();
            break;
          case 'backward':
            robotService.moveBackward();
            break;
          case 'left':
            robotService.moveLeft();
            break;
          case 'right':
            robotService.moveRight();
            break;
        }
        setState(() => _movimiento = label);
      },
      onPointerUp: (_) {
        robotService.stop();
        setState(() => _movimiento = 'Quieto');
      },
      child: ElevatedButton(
        onPressed: () {}, // Listener handles the logic, so this can be empty
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black.withValues(alpha: 0.7),
          foregroundColor: config.textColor,
          minimumSize: Size(120 * config.fontScale, 120 * config.fontScale),
          textStyle: TextStyle(
              fontSize: 28 * config.fontScale,
              fontFamily: 'Century_Gothic',
              color: config.textColor),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          elevation: 10,
        ),
        child: Icon(icon, size: 54 * config.fontScale, color: config.textColor),
      ),
    );
  }

  Widget _buildJoystick(AppConfig config) {
    return GestureDetector(
      onPanUpdate: (details) {
        final local =
            details.localPosition - Offset(_joystickRadius, _joystickRadius);
        final maxDistance = _joystickRadius - _knobRadius;
        Offset clamped = local;
        if (local.distance > maxDistance) {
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
                gradient: RadialGradient(colors: [
                  config.accentColor.withValues(alpha: 0.7),
                  Colors.teal.shade700.withValues(alpha: 0.7),
                  Colors.black.withValues(alpha: 0.7)
                ], center: Alignment.center, radius: 0.95),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 24,
                      spreadRadius: 4)
                ],
                border: Border.all(color: config.accentColor, width: 4),
              ),
              child: Stack(
                children: [
                  Align(
                      alignment: Alignment.topCenter,
                      child: Icon(Icons.arrow_upward,
                          color: config.textColor,
                          size: 60 * config.fontScale)),
                  Align(
                      alignment: Alignment.bottomCenter,
                      child: Icon(Icons.arrow_downward,
                          color: config.textColor,
                          size: 60 * config.fontScale)),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Icon(Icons.arrow_back,
                          color: config.textColor,
                          size: 60 * config.fontScale)),
                  Align(
                      alignment: Alignment.centerRight,
                      child: Icon(Icons.arrow_forward,
                          color: config.textColor,
                          size: 60 * config.fontScale)),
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
                      end: Alignment.bottomRight),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.teal.shade900.withValues(alpha: 0.5),
                        blurRadius: 12,
                        offset: const Offset(2, 4))
                  ],
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Center(
                    child: Icon(Icons.circle,
                        color: Colors.teal.shade900,
                        size: 44 * config.fontScale)),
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
          shrinkWrap: true,
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: Text('Menú Principal',
                    style: TextStyle(fontSize: 18 * fontScale)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: textColor,
                  textStyle: TextStyle(
                      fontSize: 18 * fontScale, fontFamily: 'Century_Gothic'),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 8,
                  minimumSize: Size(140 * fontScale, 44 * fontScale),
                ),
              ),
            ),
            SizedBox(height: 12 * fontScale),
            Text('CONTROL MANUAL',
                style: TextStyle(
                    fontFamily: 'Century_Gothic',
                    fontSize: 44 * fontScale,
                    fontWeight: FontWeight.bold,
                    color: accent,
                    shadows: [
                      Shadow(
                          blurRadius: 12,
                          color: Colors.black.withValues(alpha: 0.7),
                          offset: const Offset(2, 4))
                    ])),

            SizedBox(height: 18 * fontScale),
            Column(
              children: [
                // UPDATED: Status display now listens to the MQTT service
                ValueListenableBuilder<RobotConnectionState>(
                  valueListenable: robotService.connectionState,
                  builder: (context, state, child) {
                    Color statusColor;
                    String statusText;
                    switch (state) {
                      case RobotConnectionState.connected:
                        statusColor = Colors.greenAccent;
                        statusText = "Conectado";
                        break;
                      case RobotConnectionState.connecting:
                        statusColor = Colors.yellowAccent;
                        statusText = "Conectando...";
                        break;
                      case RobotConnectionState.error:
                        statusColor = Colors.redAccent;
                        statusText = "Error de Conexión";
                        break;
                      default:
                        statusColor = Colors.orangeAccent;
                        statusText = "Desconectado";
                    }
                    return Text("Estado: $statusText",
                        style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18 * fontScale));
                  },
                ),
                SizedBox(height: 8 * fontScale),
                // UPDATED: Real-time feedback from robot
                ValueListenableBuilder<String>(
                  valueListenable: robotService.lastTaskFeedback,
                  builder: (context, feedback, child) => Text(feedback,
                      style: TextStyle(
                          color: textColor.withValues(alpha: 0.8),
                          fontStyle: FontStyle.italic,
                          fontSize: 16 * fontScale)),
                ),
                // UPDATED: Real-time robot pose display
                ValueListenableBuilder<Map<String, dynamic>>(
                  valueListenable: robotService.robotPose,
                  builder: (context, pose, child) => Text(
                    "Posición: X: ${pose['x']?.toStringAsFixed(2) ?? '0.00'}, "
                    "Y: ${pose['y']?.toStringAsFixed(2) ?? '0.00'}, "
                    "θ: ${pose['theta']?.toStringAsFixed(2) ?? '0.00'}",
                    style: TextStyle(
                        color: textColor.withValues(alpha: 0.8),
                        fontSize: 14 * fontScale),
                  ),
                ),
              ],
            ),
            SizedBox(height: 18 * fontScale),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: 10 * fontScale),
                        child: Text(
                          _movimiento == 'Quieto'
                              ? 'El robot está detenido.'
                              : 'El robot está realizando: $_movimiento',
                          style: TextStyle(
                              fontSize: 20 * fontScale,
                              color: textColor,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Century_Gothic'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                                color: accent.withValues(alpha: 0.2),
                                blurRadius: 12,
                                spreadRadius: 2)
                          ],
                        ),
                        padding: EdgeInsets.all(12 * fontScale),
                        child: Column(
                          children: [
                            // UPDATED: Control buttons use MQTT service
                            _controlButton(Icons.arrow_upward, 'Avanzando',
                                'forward', config),
                            SizedBox(height: 8 * fontScale),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _controlButton(Icons.arrow_back, 'Izquierda',
                                    'left', config),
                                SizedBox(width: 8 * fontScale),
                                // Stop button
                                ElevatedButton(
                                  onPressed: () {
                                    robotService.stop();
                                    setState(() => _movimiento = 'Quieto');
                                  },
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          Colors.black.withValues(alpha: 0.7),
                                      foregroundColor: config.textColor,
                                      minimumSize: Size(120 * config.fontScale,
                                          120 * config.fontScale),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(28))),
                                  child: Icon(Icons.stop,
                                      size: 54 * config.fontScale,
                                      color: config.textColor),
                                ),
                                SizedBox(width: 8 * fontScale),
                                _controlButton(Icons.arrow_forward, 'Derecha',
                                    'right', config),
                              ],
                            ),
                            SizedBox(height: 8 * fontScale),
                            _controlButton(Icons.arrow_downward,
                                'Retrocediendo', 'backward', config),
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
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Joystick',
                          style: TextStyle(
                              fontSize: 22 * fontScale,
                              fontWeight: FontWeight.bold,
                              color: textColor)),
                      SizedBox(height: 12 * fontScale),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                                color: accent.withValues(alpha: 0.15),
                                blurRadius: 8,
                                spreadRadius: 1)
                          ],
                        ),
                        padding: EdgeInsets.all(8 * fontScale),
                        child: _buildJoystick(config),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 18 * fontScale),

            // --- UPDATED: Gardener, Speed, and Emergency controls ---
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12 * fontScale,
              runSpacing: 12 * fontScale,
              children: [
                ElevatedButton.icon(
                  onPressed: () => robotService.startDrillCycle(),
                  icon: Icon(Icons.build_circle_outlined, size: 28 * fontScale),
                  label: Text('Ciclo Taladro',
                      style: TextStyle(fontSize: 18 * fontScale)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: textColor,
                      minimumSize: Size(140 * fontScale, 44 * fontScale),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      elevation: 8),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    robotService.toggleStorage();
                    setState(
                        () => _compartimentoAbierto = !_compartimentoAbierto);
                  },
                  icon: Icon(
                      _compartimentoAbierto ? Icons.lock_open : Icons.lock,
                      size: 28 * fontScale),
                  label: Text(
                      _compartimentoAbierto
                          ? 'Cerrar Almacén'
                          : 'Abrir Almacén',
                      style: TextStyle(fontSize: 18 * fontScale)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: textColor,
                      minimumSize: Size(140 * fontScale, 44 * fontScale),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      elevation: 8),
                ),
                ElevatedButton.icon(
                  onPressed: () => robotService.startWaterCycle(),
                  icon: Icon(Icons.water_drop_outlined, size: 28 * fontScale),
                  label:
                      Text('Regar', style: TextStyle(fontSize: 18 * fontScale)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: textColor,
                      minimumSize: Size(140 * fontScale, 44 * fontScale),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      elevation: 8),
                ),
              ],
            ),

            SizedBox(height: 24 * fontScale),
            Text("VELOCIDAD",
                style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 18 * fontScale,
                    letterSpacing: 1.5)),
            SizedBox(height: 8 * fontScale),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              ElevatedButton(
                  onPressed: () => robotService.setSpeed(0),
                  child: Text("Básica")),
              ElevatedButton(
                  onPressed: () => robotService.setSpeed(1),
                  child: Text("Media")),
              ElevatedButton(
                  onPressed: () => robotService.setSpeed(2),
                  child: Text("Máxima")),
            ]),

            SizedBox(height: 12 * fontScale),
            ElevatedButton.icon(
              onPressed: () => robotService.toggleRoughTerrain(),
              icon: Icon(Icons.terrain),
              label: Text("TERRENO TUMULTUOSO"),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  textStyle: TextStyle(
                      fontSize: 16 * fontScale, fontWeight: FontWeight.bold)),
            ),

            SizedBox(height: 24 * fontScale),
            ElevatedButton.icon(
              onPressed: () => robotService.emergencyStop(),
              icon: Icon(Icons.pan_tool_sharp),
              label: Text("PARADA DE EMERGENCIA"),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  textStyle: TextStyle(
                      fontSize: 18 * fontScale, fontWeight: FontWeight.bold)),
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
                  child: content)
              : content,
        ],
      ),
    );
  }
}
