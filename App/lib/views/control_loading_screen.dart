import 'dart:math';
import 'package:flutter/material.dart';
import '../config/config_provider.dart';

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
      duration: const Duration(seconds: 6),
    )..repeat();
    _simulateLoading();
  }

  Future<void> _simulateLoading() async {
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 40));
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
    final config = ConfigProvider.of(context);
    final isDark = config.darkMode;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backgroundImage, fit: BoxFit.cover),
          Container(color: Colors.teal.shade900.withValues(alpha: 0.7)),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Dibujo animado de control de videojuego
                SizedBox(
                  width: 360,
                  height: 280,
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
        ],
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
