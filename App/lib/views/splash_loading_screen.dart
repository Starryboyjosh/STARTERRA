import 'dart:math';
import 'package:flutter/material.dart';

class SplashLoadingScreen extends StatefulWidget {
  final Future<void> Function() onInit;
  const SplashLoadingScreen({super.key, required this.onInit});

  @override
  State<SplashLoadingScreen> createState() => _SplashLoadingScreenState();
}

class _SplashLoadingScreenState extends State<SplashLoadingScreen>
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
    // Simula carga y actualiza la barra de progreso
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 40));
      setState(() => _progress = i / 100);
    }
    await widget.onInit();
    // Elimina la navegación pushReplacement
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                // Árbol animado con hojas cayendo
                SizedBox(
                  width: 340,
                  height: 420,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: TreeWithFallingLeavesPainter(
                          _controller.value,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 40),
                // Barra de carga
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

class TreeWithFallingLeavesPainter extends CustomPainter {
  final double animationValue;
  TreeWithFallingLeavesPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final trunkPaint = Paint()..color = Colors.brown.shade700;
    final leafPaint = Paint()..color = Colors.greenAccent.shade400;
    final leafFallingPaint = Paint()..color = Colors.greenAccent.shade100;

    // Dibuja el tronco
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 10, size.height - 80, 20, 80),
      trunkPaint,
    );

    // Dibuja la copa del árbol
    canvas.drawCircle(Offset(size.width / 2, size.height - 100), 60, leafPaint);

    // Dibuja hojas cayendo (3 hojas animadas)
    for (int i = 0; i < 3; i++) {
      final t = (animationValue + i * 0.33) % 1.0;
      final x = size.width / 2 + cos(i * pi / 2) * 40 + sin(t * pi) * 30;
      final y = size.height - 100 + t * 120;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 18, height: 10),
        leafFallingPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant TreeWithFallingLeavesPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}
