import 'package:flutter/material.dart';
import 'scheduler_view.dart';
import 'robot_control_view.dart';

class MobileHomeView extends StatelessWidget {
  const MobileHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modo Móvil")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'STARTERRA',
                style: TextStyle(
                  fontSize: 32,
                  fontFamily: 'Stardew Valley',
                  color: Colors.purple,
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Acceso al Control Manual
            OptionCard(
              icon: Icons.gamepad,
              label: 'Control Manual',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManualControlView()),
                );
              },
            ),

            OptionCard(icon: Icons.map, label: 'Editor de Mapa', onTap: () {}),
            OptionCard(
              icon: Icons.date_range,
              label: 'Programar Ciclos',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SchedulerView()),
                );
              },
            ),
            OptionCard(icon: Icons.settings, label: 'Opción A'),
            OptionCard(icon: Icons.extension, label: 'Opción B'),
            OptionCard(icon: Icons.bolt, label: 'Opción C'),
          ],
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
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10),
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            children: [
              Icon(icon, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
