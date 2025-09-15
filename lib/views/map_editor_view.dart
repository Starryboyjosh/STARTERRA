import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../config/config_provider.dart';

class MapEditorView extends StatefulWidget {
  const MapEditorView({super.key});

  @override
  State<MapEditorView> createState() => _MapEditorViewState();
}

class _MapEditorViewState extends State<MapEditorView>
    with SingleTickerProviderStateMixin {
  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  bool _loading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final TransformationController _controller = TransformationController();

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

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final fontScale = config.fontScale;

    if (!isDesktop) {
      return const Scaffold(
        body: Center(
          child: Text("El editor de mapas solo está disponible en escritorio."),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(backgroundImage, fit: BoxFit.cover),
          ),
          if (_loading)
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Card(
                  elevation: 16,
                  color: Colors.grey[850]?.withOpacity(0.92),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                    side: BorderSide(
                      color: Colors.greenAccent.shade200.withOpacity(0.7),
                      width: 4,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: CustomPaint(painter: SlamMapPainter()),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Editor de Mapa',
                          style: TextStyle(
                            fontFamily: 'Century_Gothic',
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: Colors.greenAccent.shade100,
                          ),
                        ),
                        const SizedBox(height: 24),
                        CircularProgressIndicator(
                          color: Colors.greenAccent.shade200,
                          backgroundColor: Colors.grey[800],
                          strokeWidth: 6,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Cargando mapa SLAM...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontFamily: 'Century_Gothic',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (!_loading)
            Row(
              children: [
                Container(
                  width: 240 * fontScale,
                  color: Colors.grey[850],
                  padding: const EdgeInsets.symmetric(
                    vertical: 32,
                    horizontal: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "🛠️ Herramientas",
                        style: TextStyle(color: Colors.white70, fontSize: 18),
                      ),
                      const SizedBox(height: 20),
                      _menuButton("Mostrar Posición", Icons.location_searching),
                      _menuButton("Zonas de Riego", Icons.spa),
                      _menuButton("Explorar SLAM", Icons.radar),
                      _menuButton("Guardar Mapa", Icons.save),
                      const Spacer(),
                      const Divider(color: Colors.white24),
                      _menuButton(
                        "Volver",
                        Icons.arrow_back,
                        onTap: () {
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),

                // Contenido principal con barra superior
                Expanded(
                  child: Column(
                    children: [
                      // Barra superior
                      Container(
                        height: 60 * fontScale,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        color: Colors.grey[850],
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          "Mapa SLAM",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Mapa interactivo
                      Expanded(
                        child: InteractiveViewer(
                          transformationController: _controller,
                          maxScale: 10,
                          minScale: 0.4,
                          child: Stack(
                            children: [
                              // Mapa
                              Image.asset(
                                'lib/assets/logo.png',
                                fit: BoxFit.contain,
                              ),

                              // Posición del robot (simulada por ahora)
                              const Positioned(
                                left: 300,
                                top: 250,
                                child: Icon(
                                  Icons.smart_toy,
                                  color: Colors.greenAccent,
                                  size: 36,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _menuButton(String label, IconData icon, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ElevatedButton.icon(
        onPressed: onTap ?? () {},
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[700],
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          alignment: Alignment.centerLeft,
        ),
      ),
    );
  }
}

class SlamMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = Colors.grey[900]!;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final gridPaint =
        Paint()
          ..color = Colors.greenAccent.shade100.withOpacity(0.3)
          ..strokeWidth = 2;

    // Dibuja líneas de cuadrícula
    for (double i = 20; i < size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), gridPaint);
      canvas.drawLine(Offset(0, i), Offset(size.width, i), gridPaint);
    }

    // Dibuja puntos SLAM
    final pointPaint = Paint()..color = Colors.greenAccent.shade200;
    final points = [
      Offset(30, 30),
      Offset(90, 40),
      Offset(60, 80),
      Offset(40, 100),
      Offset(100, 100),
      Offset(80, 60),
    ];
    for (final p in points) {
      canvas.drawCircle(p, 6, pointPaint);
    }

    // Dibuja líneas entre puntos
    final linePaint =
        Paint()
          ..color = Colors.greenAccent.shade400
          ..strokeWidth = 3;
    for (int i = 0; i < points.length - 1; i++) {
      canvas.drawLine(points[i], points[i + 1], linePaint);
    }

    // Dibuja el robot
    final robotPaint = Paint()..color = Colors.greenAccent.shade700;
    canvas.drawCircle(points[2], 10, robotPaint);
    final eyePaint = Paint()..color = Colors.white;
    canvas.drawCircle(points[2] + Offset(-3, -3), 2, eyePaint);
    canvas.drawCircle(points[2] + Offset(3, -3), 2, eyePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
