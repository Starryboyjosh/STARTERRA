import 'package:flutter/material.dart';
import 'scheduler_view.dart'; // Ajusta según la ruta en tu proyecto
import 'robot_control_view.dart'; // Importa la vista de control manual
import 'map_editor_view.dart'; // Importa la vista del editor de mapa

class DesktopHomeView extends StatelessWidget {
  const DesktopHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor eliminado
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Stack(
                alignment: Alignment.center,
                children: [
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 200,
                        fontFamily: 'Stardew Valley',
                        foreground:
                            Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 6
                              ..color = Colors.black,
                      ),
                      children: const [
                        TextSpan(text: 'STAR'),
                        TextSpan(text: 'TERRA'),
                      ],
                    ),
                  ),
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 200,
                        fontFamily: 'Stardew Valley',
                      ),
                      children: [
                        TextSpan(
                          text: 'STAR',
                          style: TextStyle(color: Colors.purple),
                        ),
                        TextSpan(
                          text: 'TERRA',
                          style: TextStyle(color: Colors.brown),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 60),
              Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: [
                  OptionCard(
                    icon: Icons.gamepad,
                    label: 'Control Manual',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManualControlView(),
                        ),
                      );
                    },
                  ),
                  OptionCard(
                    icon: Icons.map,
                    label: 'Editor de Mapa',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MapEditorView(),
                        ),
                      );
                    },
                  ),
                  OptionCard(
                    icon: Icons.date_range,
                    label: 'Programar Ciclos',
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
              const SizedBox(height: 40),
              Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: const [
                  OptionCard(icon: Icons.settings, label: 'Opción A'),
                  OptionCard(icon: Icons.extension, label: 'Opción B'),
                  OptionCard(icon: Icons.bolt, label: 'Opción C'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OptionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const OptionCard({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 120,
      child: Card(
        elevation: 6,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 40),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
