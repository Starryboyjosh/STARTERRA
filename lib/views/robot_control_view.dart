import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';

class ManualControlView extends StatefulWidget {
  const ManualControlView({super.key});

  @override
  State<ManualControlView> createState() => _ManualControlViewState();
}

class _ManualControlViewState extends State<ManualControlView> {
  String _movimiento = 'Quieto';
  bool _taladroActivo = false;
  bool _compartimentoAbierto = false;
  final FocusNode _focusNode = FocusNode();

  bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    if (_isDesktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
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

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  // --- Joystick State ---
  Offset _joystickOffset = Offset.zero;
  static const double _joystickRadius = 140; // Más grande
  static const double _knobRadius = 50;      // Más grande

  void _onJoystickChanged(Offset offset) {
    setState(() {
      _joystickOffset = offset;
    });

    // Determinar dirección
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

  Widget _buildJoystick() {
    return GestureDetector(
      onPanUpdate: (details) {
        final local = details.localPosition - Offset(_joystickRadius, _joystickRadius);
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
            // Fondo con gradiente y sombra
            Container(
              width: _joystickRadius * 2,
              height: _joystickRadius * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.tealAccent.shade100.withOpacity(0.7),
                    Colors.teal.shade700.withOpacity(0.7),
                    Colors.black.withOpacity(0.7)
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
                border: Border.all(color: Colors.tealAccent.shade100, width: 4),
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: Icon(Icons.arrow_upward, color: Colors.white70, size: 60),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Icon(Icons.arrow_downward, color: Colors.white70, size: 60),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(Icons.arrow_back, color: Colors.white70, size: 60),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Icon(Icons.arrow_forward, color: Colors.white70, size: 60),
                  ),
                ],
              ),
            ),
            // Knob con efecto de brillo
            Positioned(
              left: _joystickRadius + _joystickOffset.dx - _knobRadius,
              top: _joystickRadius + _joystickOffset.dy - _knobRadius,
              child: Container(
                width: _knobRadius * 2,
                height: _knobRadius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.white, Colors.tealAccent.shade100],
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
                  child: Icon(Icons.circle, color: Colors.teal.shade900, size: 44),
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
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Botón de regresar al menú principal
          Align(
            alignment: Alignment.centerLeft,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Menú Principal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.tealAccent.shade100,
                textStyle: const TextStyle(fontSize: 22, fontFamily: 'Century_Gothic'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 8,
                minimumSize: const Size(200, 60),
              ),
            ),
          ),
          Text(
            'CONTROL MANUAL',
            style: TextStyle(
              fontFamily: 'Century_Gothic',
              fontSize: 64,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Flechas WASD táctiles
                    Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [_controlButton(Icons.arrow_upward, 'Avanzando')],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _controlButton(Icons.arrow_back, 'Izquierda'),
                            const SizedBox(width: 24),
                            _controlButton(Icons.stop, 'Quieto'),
                            const SizedBox(width: 24),
                            _controlButton(Icons.arrow_forward, 'Derecha'),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _controlButton(Icons.arrow_downward, 'Retrocediendo'),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 48),
              // Joystick a la derecha
              Expanded(
                flex: 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Joystick',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        )),
                    const SizedBox(height: 28),
                    _buildJoystick(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          _toggleButton(
            iconOn: Icons.build,
            iconOff: Icons.build_circle,
            active: _taladroActivo,
            labelOn: 'Apagar Taladro',
            labelOff: 'Encender Taladro',
            onTap: _toggleTaladro,
          ),
          const SizedBox(height: 32),
          Text(
            'Compartimento semilla: ${_compartimentoAbierto ? 'ABIERTO' : 'CERRADO'}',
            style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _abrirCompartimento,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.tealAccent.shade100,
                  minimumSize: const Size(180, 60),
                  textStyle: const TextStyle(fontSize: 24, fontFamily: 'Century_Gothic'),
                ),
                child: const Text('Abrir'),
              ),
              const SizedBox(width: 32),
              ElevatedButton(
                onPressed: _cerrarCompartimento,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.tealAccent.shade100,
                  minimumSize: const Size(180, 60),
                  textStyle: const TextStyle(fontSize: 24, fontFamily: 'Century_Gothic'),
                ),
                child: const Text('Cerrar'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'MOVIMIENTO WASD SOLAMENTE PARA DESKTOP',
            style: TextStyle(
              fontStyle: FontStyle.italic,
              color: Colors.white70,
              fontSize: 28,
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
        ],
      ),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'lib/assets/fond.jpeg',
            fit: BoxFit.cover,
          ),
          Container(
            color: Colors.black.withOpacity(0.5),
          ),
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

  Widget _controlButton(IconData icon, String label) {
    return ElevatedButton(
      onPressed: () => _setMovimiento(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black.withOpacity(0.7),
        foregroundColor: Colors.tealAccent.shade100,
        minimumSize: const Size(120, 120),
        textStyle: const TextStyle(fontSize: 28, fontFamily: 'Century_Gothic'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        elevation: 10,
      ),
      child: Icon(icon, size: 54),
    );
  }

  Widget _toggleButton({
    required IconData iconOn,
    required IconData iconOff,
    required bool active,
    required String labelOn,
    required String labelOff,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(active ? iconOn : iconOff, size: 36),
      label: Text(active ? labelOn : labelOff),
      style: ElevatedButton.styleFrom(
        backgroundColor: active ? Colors.red.shade700 : Colors.teal.shade700,
        foregroundColor: Colors.tealAccent.shade100,
        minimumSize: const Size(320, 80),
        textStyle: const TextStyle(fontSize: 28, fontFamily: 'Century_Gothic'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        elevation: 10,
      ),
    );
  }
}