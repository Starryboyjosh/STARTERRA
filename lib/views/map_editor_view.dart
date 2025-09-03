import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/config_provider.dart';
import 'settings_view.dart';

class MapEditorView extends StatelessWidget {
  const MapEditorView({super.key});

  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  @override
  Widget build(BuildContext context) {
    if (!isDesktop) {
      return const Scaffold(
        body: Center(
          child: Text("El editor de mapas solo está disponible en escritorio."),
        ),
      );
    }

    return const _DesktopMapEditor();
  }
}

class _DesktopMapEditor extends StatefulWidget {
  const _DesktopMapEditor();

  @override
  State<_DesktopMapEditor> createState() => _DesktopMapEditorState();
}

class _DesktopMapEditorState extends State<_DesktopMapEditor> {
  final TransformationController _controller = TransformationController();

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Row(
        children: [
          // Panel izquierdo (menú vertical)
          Container(
            width: 240,
            color: Colors.grey[850],
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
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
                  height: 60,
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

ElevatedButton.icon(
  style: ElevatedButton.styleFrom(
    backgroundColor: config.accentColor,
    foregroundColor: Colors.black,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    elevation: 8,
    minimumSize: Size(56 * config.fontScale, 56 * config.fontScale),
    padding: EdgeInsets.symmetric(horizontal: 20 * config.fontScale, vertical: 12 * config.fontScale),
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
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsView()));
  },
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
                        Image.asset('lib/assets/logo.png', fit: BoxFit.contain),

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
