import 'package:flutter/material.dart';
import '../config/config_provider.dart';
import 'scheduler_view.dart';
import 'robot_control_view.dart';
import 'package:flutter/gestures.dart';
import 'map_editor_view.dart';
import 'settings_view.dart';

class DesktopHomeView extends StatefulWidget {
  const DesktopHomeView({super.key});

  @override
  State<DesktopHomeView> createState() => _DesktopHomeViewState();
}

class _DesktopHomeViewState extends State<DesktopHomeView>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('lib/assets/fond.jpeg', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.5)),
          FadeTransition(
            opacity: _fadeAnimation,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        Text(
                          'STARTERRA',
                          style: TextStyle(
                            fontFamily: 'Century_Gothic',
                            fontSize: 120 * config.fontScale,
                            fontWeight: FontWeight.bold,
                            foreground:
                                Paint()
                                  ..style = PaintingStyle.stroke
                                  ..strokeWidth = 8
                                  ..color = Colors.black,
                          ),
                        ),
                        Text(
                          'STARTERRA',
                          style: TextStyle(
                            fontFamily: 'Century_Gothic',
                            fontSize: 120 * config.fontScale,
                            fontWeight: FontWeight.bold,
                            color: config.accentColor.withOpacity(0.97),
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
                    SizedBox(height: 60 * config.fontScale),
                    Wrap(
                      spacing: 28 * config.fontScale,
                      runSpacing: 28 * config.fontScale,
                      alignment: WrapAlignment.center,
                      children: [
                        AnimatedOptionCard(
                          icon: Icons.gamepad,
                          label: 'Control Manual',
                          color: config.accentColor,
                          fontScale: config.fontScale,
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
                          color: config.accentColor,
                          fontScale: config.fontScale,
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
                          color: config.accentColor,
                          fontScale: config.fontScale,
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
                    SizedBox(height: 32 * config.fontScale),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: config.accentColor,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        elevation: 8,
                        minimumSize: Size(
                          56 * config.fontScale,
                          56 * config.fontScale,
                        ),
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
                          MaterialPageRoute(
                            builder: (_) => const SettingsView(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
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
  final double fontScale;
  final VoidCallback? onTap;

  const AnimatedOptionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.fontScale,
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
  bool _hovering = false;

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
                width: 320 * widget.fontScale,
                height: 180 * widget.fontScale,
                child: Card(
                  elevation: _hovering ? 22 : 12,
                  color: Colors.teal.shade900.withOpacity(0.85),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                    side: BorderSide(
                      color:
                          _hovering
                              ? widget.color.withOpacity(0.7)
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
                          Icon(
                            widget.icon,
                            size: _iconSize.value * widget.fontScale,
                            color: widget.color,
                          ),
                          SizedBox(height: 12 * widget.fontScale),
                          Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18 * widget.fontScale,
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
