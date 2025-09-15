import 'package:flutter/material.dart';
import '../config/app_config.dart';
import 'scheduler_view.dart';
import 'robot_control_view.dart';
import '../config/config_provider.dart';

EdgeInsets eiAll(double value) => EdgeInsets.all(value);
EdgeInsets eiSym({double horizontal = 0, double vertical = 0}) =>
    EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);

class MobileHomeView extends StatelessWidget {
  const MobileHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final fontScale = config.fontScale;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Modo Móvil"),
        toolbarHeight: 56 * fontScale,
      ),
      body: Padding(
        padding: eiAll(16.0 * fontScale),
        child: ListView(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Text(
                'STARTERRA',
                style: TextStyle(
                  fontSize: 32 * fontScale,
                  fontFamily: 'Stardew Valley',
                  color: Colors.purple,
                ),
              ),
            ),
            SizedBox(height: 30 * fontScale),

            // Acceso al Control Manual
            AnimatedOptionCard(
              icon: Icons.sports_esports,
              label: 'Control Manual',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManualControlView()),
                );
              },
            ),
            AnimatedOptionCard(
              icon: Icons.terrain,
              label: 'Editor de Mapa',
              onTap: () {},
            ),
            AnimatedOptionCard(
              icon: Icons.calendar_month,
              label: 'Programar Ciclos',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SchedulerView()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedOptionCard extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const AnimatedOptionCard({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  State<AnimatedOptionCard> createState() => _AnimatedOptionCardState();
}

class _AnimatedOptionCardState extends State<AnimatedOptionCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _iconSize;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
      lowerBound: 0.0,
      upperBound: 0.1,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(_controller);
    _iconSize = Tween<double>(begin: 44, end: 54).animate(_controller);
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scale.value,
            child: Card(
              margin: eiSym(vertical: 10),
              elevation: 4,
              child: Padding(
                padding: eiSym(vertical: 16, horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      widget.icon,
                      size: _iconSize.value,
                      color: Colors.deepPurple,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Text(
                        widget.label,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
