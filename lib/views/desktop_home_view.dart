import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'scheduler_view.dart';
import 'robot_control_view.dart';
import 'map_editor_view.dart';

class DesktopHomeView extends StatelessWidget {
  const DesktopHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo de la app con la imagen fond.jpeg
          Image.asset(
            'lib/assets/fond.jpeg',
            fit: BoxFit.cover,
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Título centrado con contorno negro
                  Stack(
                    children: [
                      // Contorno negro
                      Text(
                        'STARTERRA',
                        style: TextStyle(
                          fontFamily: 'Century_Gothic',
                          fontSize: 150,
                          fontWeight: FontWeight.bold,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 8
                            ..color = Colors.black,
                        ),
                      ),
                      // Relleno color
                      Text(
                        'STARTERRA',
                        style: TextStyle(
                          fontFamily: 'Century_Gothic',
                          fontSize: 150,
                          fontWeight: FontWeight.bold,
                          color: Colors.tealAccent.shade100.withOpacity(0.97),
                          shadows: [
                            Shadow(
                              blurRadius: 18,
                              color: Colors.black.withOpacity(0.6),
                              offset: const Offset(3, 6),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 75),
                  Wrap(
                    spacing: 28,
                    runSpacing: 28,
                    alignment: WrapAlignment.center,
                    children: [
                      AnimatedOptionCard(
                        icon: Icons.gamepad,
                        label: 'Control Manual',
                        color: Colors.teal.shade700,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ManualControlView(),
                            ),
                          );
                        },
                      ),
                      AnimatedOptionCard(
                        icon: Icons.map,
                        label: 'Editor de Mapa',
                        color: Colors.teal.shade700,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MapEditorView(),
                            ),
                          );
                        },
                      ),
                      AnimatedOptionCard(
                        icon: Icons.date_range,
                        label: 'Programar Ciclos',
                        color: Colors.teal.shade700,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SchedulerView(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedOptionCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const AnimatedOptionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  State<AnimatedOptionCard> createState() => _AnimatedOptionCardState();
}

// ...existing code...
class _AnimatedOptionCardState extends State<AnimatedOptionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _iconSize;
  bool _hovering = false;

  // Color verde del logo STARTERRA
  final Color starrterraGreen = const Color(0xFF00FFB0);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 180),
      vsync: this,
      lowerBound: 0.0,
      upperBound: 0.12,
    );
    _scale = Tween<double>(begin: 1.0, end: 1.08).animate(_controller);
    _iconSize = Tween<double>(begin: 56, end: 68).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    if (widget.onTap != null) widget.onTap!();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  void _onEnter(PointerEnterEvent event) {
    if (!_hovering) {
      setState(() => _hovering = true);
      _controller.forward();
    }
  }

  void _onExit(PointerExitEvent event) {
    if (_hovering) {
      setState(() => _hovering = false);
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scale.value,
              child: SizedBox(
                width: 320,
                height: 180,
                child: Card(
                  elevation: _hovering ? 22 : 12,
                  color: _hovering
                      ? Colors.teal.shade900.withOpacity(0.85)
                      : Colors.teal.shade800.withOpacity(0.65), // Fondo que combina
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                    side: BorderSide(
                      color: _hovering
                          ? starrterraGreen.withOpacity(0.7)
                          : Colors.teal.shade700.withOpacity(0.5),
                      width: _hovering ? 4 : 2,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(32),
                    onTap: widget.onTap,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(widget.icon, size: _iconSize.value, color: starrterraGreen),
                          const SizedBox(height: 12),
                          Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: Colors.tealAccent.shade100,
                              fontFamily: 'Century_Gothic',
                              shadows: [
                                Shadow(
                                  blurRadius: 8,
                                  color: Colors.black.withOpacity(0.7),
                                  offset: const Offset(2, 4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}