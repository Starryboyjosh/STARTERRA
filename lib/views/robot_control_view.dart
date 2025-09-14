import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';
import 'settings_view.dart';

// --- Pantalla de carga animada con control de videojuego ---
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
      setState(() => _progress = i / 100);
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
            // Dibujo animado de control de videojuego
            SizedBox(
              width: 220,
              height: 160,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    painter: GamepadPainter(_controller.value),
                  );
                },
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
            Text(
              'Cargando...',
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
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.3);

    // Sombra
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.85),
        width: 120,
        height: 18,
      ),
      shadowPaint,
    );

    // Cuerpo del control
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 180,
          height: 60,
        ),
        const Radius.circular(40),
      ),
      bodyPaint,
    );

    // Palancas animadas
    final stickOffset = sin(animationValue * 2 * pi) * 8;
    canvas.drawCircle(
      Offset(size.width / 2 - 45, size.height / 2 + stickOffset),
      12,
      accentPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2 + 45, size.height / 2 - stickOffset),
      12,
      accentPaint,
    );

    // Botones
    canvas.drawCircle(
      Offset(size.width / 2 + 60, size.height / 2 - 10),
      8,
      buttonPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2 + 75, size.height / 2 + 5),
      8,
      buttonPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2 - 60, size.height / 2 - 10),
      8,
      buttonPaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2 - 75, size.height / 2 + 5),
      8,
      buttonPaint,
    );

    // D-pad
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width / 2 - 60, size.height / 2 + 15),
        width: 18,
        height: 6,
      ),
      accentPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width / 2 - 60, size.height / 2 + 15),
        width: 6,
        height: 18,
      ),
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant GamepadPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

// --- Pantalla principal de control manual con fade-in ---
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

  // Control manual
  String _movimiento = 'Quieto';
  bool _taladroActivo = false;
  bool _compartimentoAbierto = false;
  final FocusNode _focusNode = FocusNode();

  bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows;

  // Joystick
  Offset _joystickOffset = Offset.zero;
  static const double _joystickRadius = 140;
  static const double _knobRadius = 50;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
  }

  void _handleKey(RawKeyEvent event) {
    if (!_isDesktop) return;

    if (event is RawKeyDownEvent) {
      switch (event.logicalKey.keyLabel.toLowerCase()) {
        case 'w':
          _setMovimiento('Avanzando');
          break;
        case 'a':
          _setMovimiento('Izquierda');
          break;
        case 's':
          _setMovimiento('Retrocediendo');
          break;
        case 'd':
          _setMovimiento('Derecha');
          break;
      }
    } else if (event is RawKeyUpEvent) {
      final key = event.logicalKey.keyLabel.toLowerCase();
      if (['w', 'a', 's', 'd'].contains(key)) {
        _setMovimiento('Quieto');
      }
    }
  }

  void _setMovimiento(String mov) {
    setState(() => _movimiento = mov);
    debugPrint('Movimiento: $mov');
  }

  void _toggleTaladro() {
    setState(() => _taladroActivo = !_taladroActivo);
    debugPrint('Taladro: ${_taladroActivo ? 'Activado' : 'Desactivado'}');
  }

  void _abrirCompartimento() {
    setState(() => _compartimentoAbierto = true);
    debugPrint('Compartimento abierto');
  }

  void _cerrarCompartimento() {
    setState(() => _compartimentoAbierto = false);
    debugPrint('Compartimento cerrado');
  }

  void _onJoystickChanged(Offset offset) {
    setState(() {
      _joystickOffset = offset;
    });

    if (offset.distance < 15) {
      _setMovimiento('Quieto');
      return;
    }
    final angle = offset.direction;
    if (angle >= -pi / 4 && angle < pi / 4) {
      _setMovimiento('Derecha');
    } else if (angle >= pi / 4 && angle < 3 * pi / 4) {
      _setMovimiento('Retrocediendo');
    } else if (angle >= -3 * pi / 4 && angle < -pi / 4) {
      _setMovimiento('Avanzando');
    } else {
      _setMovimiento('Izquierda');
    }
  }

  void _onJoystickEnd() {
    setState(() {
      _joystickOffset = Offset.zero;
    });
    _setMovimiento('Quieto');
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
                    config.accentColor.withOpacity(0.7),
                    Colors.teal.shade700.withOpacity(0.7),
                    Colors.black.withOpacity(0.7),
                  ],
                  center: Alignment.center,
                  radius: 0.95,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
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
                      color: Colors.white70,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Icon(
                      Icons.arrow_downward,
                      color: Colors.white70,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.arrow_back,
                      color: Colors.white70,
                      size: 60 * config.fontScale,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      Icons.arrow_forward,
                      color: Colors.white70,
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
                      color: Colors.teal.shade900.withOpacity(0.5),
                      blurRadius: 12,
                      offset: const Offset(2, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Center(
                  child: Icon(
                    Icons.circle,
                    color: Colors.teal.shade900,
                    size: 44 * config.fontScale,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlButton(IconData icon, String label, AppConfig config) {
    return ElevatedButton(
      onPressed: () => _setMovimiento(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black.withOpacity(0.7),
        foregroundColor: config.accentColor,
        minimumSize: Size(120 * config.fontScale, 120 * config.fontScale),
        textStyle: TextStyle(
          fontSize: 28 * config.fontScale,
          fontFamily: 'Century_Gothic',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        elevation: 10,
      ),
      child: Icon(icon, size: 54 * config.fontScale),
    );
  }

  Widget _toggleButton({
    required IconData iconOn,
    required IconData iconOff,
    required bool active,
    required String labelOn,
    required String labelOff,
    required VoidCallback onTap,
    required AppConfig config,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(active ? iconOn : iconOff, size: 36 * config.fontScale),
      label: Text(
        active ? labelOn : labelOff,
        style: TextStyle(fontSize: 28 * config.fontScale),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: active ? Colors.red.shade700 : Colors.teal.shade700,
        foregroundColor: config.accentColor,
        minimumSize: Size(
          180 * config.fontScale,
          60 * config.fontScale,
        ), // tamaño compacto
        textStyle: TextStyle(
          fontSize: 28 * config.fontScale,
          fontFamily: 'Century_Gothic',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        elevation: 10,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);

    if (_loading) {
      return ControlLoadingScreen(onFinish: _onLoadingFinish);
    }

    final content = FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.arrow_back),
                label: Text(
                  'Menú Principal',
                  style: TextStyle(fontSize: 22 * config.fontScale),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: config.accentColor,
                  textStyle: TextStyle(
                    fontSize: 22 * config.fontScale,
                    fontFamily: 'Century_Gothic',
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 8,
                  minimumSize: Size(
                    200 * config.fontScale,
                    60 * config.fontScale,
                  ),
                ),
              ),
            ),
            Text(
              'CONTROL MANUAL',
              style: TextStyle(
                fontFamily: 'Century_Gothic',
                fontSize: 64 * config.fontScale,
                fontWeight: FontWeight.bold,
                color: config.accentColor,
                shadows: [
                  Shadow(
                    blurRadius: 10,
                    color: Colors.black.withOpacity(0.6),
                    offset: const Offset(2, 4),
                  ),
                ],
              ),
            ),
            SizedBox(height: 32 * config.fontScale),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _controlButton(
                                Icons.arrow_upward,
                                'Avanzando',
                                config,
                              ),
                            ],
                          ),
                          SizedBox(height: 18 * config.fontScale),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _controlButton(
                                Icons.arrow_back,
                                'Izquierda',
                                config,
                              ),
                              SizedBox(width: 24 * config.fontScale),
                              _controlButton(Icons.stop, 'Quieto', config),
                              SizedBox(width: 24 * config.fontScale),
                              _controlButton(
                                Icons.arrow_forward,
                                'Derecha',
                                config,
                              ),
                            ],
                          ),
                          SizedBox(height: 18 * config.fontScale),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _controlButton(
                                Icons.arrow_downward,
                                'Retrocediendo',
                                config,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 48 * config.fontScale),
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Joystick',
                        style: TextStyle(
                          fontSize: 32 * config.fontScale,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 28 * config.fontScale),
                      _buildJoystick(config),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 24 * config.fontScale),
            _toggleButton(
              iconOn: Icons.build,
              iconOff: Icons.build_circle,
              active: _taladroActivo,
              labelOn: 'Apagar Taladro',
              labelOff: 'Encender Taladro',
              onTap: _toggleTaladro,
              config: config,
            ),
            SizedBox(height: 32 * config.fontScale),
            Text(
              'Compartimento semilla: ${_compartimentoAbierto ? 'ABIERTO' : 'CERRADO'}',
              style: TextStyle(
                fontSize: 32 * config.fontScale,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16 * config.fontScale),
            // Nuevo bloque de botones más pequeños y menos redondeados
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _abrirCompartimento,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: config.accentColor,
                    minimumSize: Size(
                      100 * config.fontScale, // más pequeño
                      40 * config.fontScale, // más bajo
                    ),
                    textStyle: TextStyle(
                      fontSize: 18 * config.fontScale, // más pequeño
                      fontFamily: 'Century_Gothic',
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        18,
                      ), // menos redondeado
                    ),
                  ),
                  child: Text(
                    'Abrir',
                    style: TextStyle(fontSize: 18 * config.fontScale),
                  ),
                ),
                SizedBox(width: 18 * config.fontScale), // menos separación
                ElevatedButton(
                  onPressed: _cerrarCompartimento,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: config.accentColor,
                    minimumSize: Size(
                      100 * config.fontScale,
                      40 * config.fontScale,
                    ),
                    textStyle: TextStyle(
                      fontSize: 18 * config.fontScale,
                      fontFamily: 'Century_Gothic',
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(
                    'Cerrar',
                    style: TextStyle(fontSize: 18 * config.fontScale),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24 * config.fontScale),
            Text(
              'MOVIMIENTO WASD SOLAMENTE PARA DESKTOP',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.white70,
                fontSize: 28 * config.fontScale,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                shadows: [
                  Shadow(
                    blurRadius: 8,
                    color: Colors.black54,
                    offset: Offset(2, 2),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16 * config.fontScale),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: config.accentColor,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                elevation: 8,
                minimumSize: Size(56 * config.fontScale, 56 * config.fontScale),
                padding: EdgeInsets.symmetric(
                  horizontal: 20 * config.fontScale,
                  vertical: 12 * config.fontScale,
                ),
              ),
              icon: Icon(Icons.settings, size: 28 * config.fontScale),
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
                  MaterialPageRoute(builder: (_) => const SettingsView()),
                );
              },
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('lib/assets/fond.jpeg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.5)),
          _isDesktop
              ? RawKeyboardListener(
                focusNode: _focusNode,
                autofocus: true,
                onKey: _handleKey,
                child: content,
              )
              : content,
        ],
      ),
    );
  }
}

class RobotControlView extends StatefulWidget {
  const RobotControlView({super.key});

  @override
  State<RobotControlView> createState() => _RobotControlViewState();
}

class _RobotControlViewState extends State<RobotControlView> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [Image.asset(backgroundImage, fit: BoxFit.cover)],
      ),
    );
  }
}
