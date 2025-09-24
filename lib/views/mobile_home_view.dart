import 'dart:io';
import 'package:flutter/material.dart';
// ✅ 1. IMPORTAR EL NUEVO PAQUETE
import 'package:auto_size_text/auto_size_text.dart';
import '../config/config_provider.dart';
import 'scheduler_view.dart';
import 'robot_control_view.dart';
import 'map_editor_view.dart';
import 'settings_view.dart';

EdgeInsets eiSym({double horizontal = 0, double vertical = 0}) =>
    EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);

class ResponsiveHomeView extends StatefulWidget {
  const ResponsiveHomeView({super.key});

  @override
  State<ResponsiveHomeView> createState() => _ResponsiveHomeViewState();
}

class _ResponsiveHomeViewState extends State<ResponsiveHomeView>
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

  Future<void> _openCmd() async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Esta función solo está disponible en escritorio."),
          ),
        );
      }
      return;
    }
    try {
      if (Platform.isWindows) {
        await Process.run('start', ['cmd.exe', '/k'], runInShell: true);
      } else if (Platform.isLinux || Platform.isMacOS) {
        await Process.start(
          'x-terminal-emulator',
          [],
          mode: ProcessStartMode.detached,
        );
      }
    } catch (e) {
      debugPrint('Error abriendo terminal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final fontScale = config.fontScale;
    config.setFontScale(fontScale);
    final accentColor = config.accentColor ?? Colors.tealAccent;
    final textColor = config.textColor ?? Colors.white;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundImage =
        isDark ? 'lib/assets/osc.jpeg' : 'lib/assets/fond.jpeg';

    final bool isMobilePlatform = Platform.isAndroid || Platform.isIOS;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backgroundImage, fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.5)),
          FadeTransition(
            opacity: _fadeAnimation,
            child: SafeArea(
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isMobileLayout = constraints.maxWidth < 650;
                    final double cardWidth =
                        isMobileLayout
                            ? (constraints.maxWidth * 0.42)
                            : constraints.maxWidth * 0.22;
                    final double cardHeight = cardWidth * 1.05;
                    final double cardSpacing = isMobileLayout ? 16.0 : 24.0;

                    return SingleChildScrollView(
                      child: Padding(
                        padding: eiSym(horizontal: 20, vertical: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // ✅ 2. REEMPLAZAR EL TÍTULO CON AutoSizeText
                            // Este widget se ajustará automáticamente sin desbordarse.
                            AutoSizeText(
                              'STARTERRA',
                              maxLines:
                                  1, // Garantiza que esté en una sola línea
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Century_Gothic',
                                fontWeight: FontWeight.bold,
                                color: accentColor.withOpacity(0.97),
                                shadows: [
                                  const Shadow(
                                    color: Colors.black,
                                    offset: Offset(-2.5, -2.5),
                                  ),
                                  const Shadow(
                                    color: Colors.black,
                                    offset: Offset(2.5, -2.5),
                                  ),
                                  const Shadow(
                                    color: Colors.black,
                                    offset: Offset(2.5, 2.5),
                                  ),
                                  const Shadow(
                                    color: Colors.black,
                                    offset: Offset(-2.5, 2.5),
                                  ),
                                  Shadow(
                                    blurRadius: 18,
                                    color: Colors.black.withOpacity(0.6),
                                    offset: const Offset(3, 6),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isMobileLayout ? 30 : 50),

                            Wrap(
                              spacing: cardSpacing,
                              runSpacing: cardSpacing,
                              alignment: WrapAlignment.center,
                              children: [
                                AnimatedOptionCard(
                                  icon: Icons.gamepad,
                                  label: 'Control Manual',
                                  color: accentColor,
                                  fontScale: fontScale,
                                  width: cardWidth,
                                  height: cardHeight,
                                  onTap:
                                      () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (_) => const ManualControlView(),
                                        ),
                                      ),
                                ),
                                AnimatedOptionCard(
                                  icon: Icons.map,
                                  label: 'Editor de Mapa',
                                  color: accentColor,
                                  fontScale: fontScale,
                                  width: cardWidth,
                                  height: cardHeight,
                                  onTap:
                                      () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const MapEditorView(),
                                        ),
                                      ),
                                ),
                                AnimatedOptionCard(
                                  icon: Icons.date_range,
                                  label: 'Programar Ciclos',
                                  color: accentColor,
                                  fontScale: fontScale,
                                  width: cardWidth,
                                  height: cardHeight,
                                  onTap:
                                      () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const SchedulerView(),
                                        ),
                                      ),
                                ),
                              ],
                            ),
                            SizedBox(height: isMobileLayout ? 30 : 40),

                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: textColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                elevation: 8,
                                padding: eiSym(
                                  horizontal: isMobileLayout ? 24 : 32,
                                  vertical: isMobileLayout ? 16 : 20,
                                ),
                              ),
                              icon: Icon(Icons.settings, size: 22 * fontScale),
                              label: Text(
                                'Configuración',
                                style: TextStyle(
                                  fontSize: 16 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Century_Gothic',
                                ),
                              ),
                              onPressed:
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const SettingsView(),
                                    ),
                                  ),
                            ),

                            if (!isMobilePlatform) ...[
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueGrey.shade700,
                                  foregroundColor: textColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  elevation: 8,
                                  padding: eiSym(
                                    horizontal: isMobileLayout ? 24 : 32,
                                    vertical: isMobileLayout ? 16 : 20,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.terminal,
                                  size: 22 * fontScale,
                                ),
                                label: Text(
                                  'Abrir CMD',
                                  style: TextStyle(
                                    fontSize: 16 * fontScale,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Century_Gothic',
                                  ),
                                ),
                                onPressed: _openCmd,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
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
  final double width;
  final double height;
  final VoidCallback? onTap;

  const AnimatedOptionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.fontScale,
    required this.width,
    required this.height,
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
      duration: const Duration(milliseconds: 180),
      vsync: this,
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.08,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    final baseIconSize = widget.width * 0.35;
    _iconSize = Tween<double>(
      begin: baseIconSize,
      end: baseIconSize * 1.2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onTap?.call();
  }

  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scale.value,
            child: SizedBox(
              width: widget.width,
              height: widget.height,
              child: Card(
                elevation: 12,
                color: Colors.teal.shade900.withOpacity(0.85),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: Colors.teal.shade700.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.icon,
                          size: _iconSize.value * widget.fontScale,
                          color: widget.color,
                        ),
                        SizedBox(height: widget.height * 0.08),
                        // ✅ 3. USAR AutoSizeText TAMBIÉN EN LAS TARJETAS
                        Expanded(
                          child: AutoSizeText(
                            widget.label,
                            textAlign: TextAlign.center,
                            maxLines:
                                2, // Permite hasta 2 líneas si es necesario
                            minFontSize:
                                10, // Tamaño mínimo para evitar texto muy pequeño
                            style: TextStyle(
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
    );
  }
}
