import 'package:flutter/material.dart';

class DesktopHomeView extends StatelessWidget {
  const DesktopHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40), // Espacio arriba
              // Título con contorno y bicolor
              Stack(
                alignment: Alignment.center,
                children: [
                  // Contorno negro
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 100,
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
                  // Relleno de colores
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 100,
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

              // Primera fila de opciones
              Wrap(
                spacing: 30,
                runSpacing: 30,
                alignment: WrapAlignment.center,
                children: const [
                  OptionCard(icon: Icons.gamepad, label: 'Control Manual'),
                  OptionCard(icon: Icons.map, label: 'Editor de Mapa'),
                  OptionCard(icon: Icons.date_range, label: 'Programar Ciclos'),
                ],
              ),

              const SizedBox(height: 40),

              // Segunda fila genérica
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

  const OptionCard({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 120,
      child: Card(
        elevation: 6,
        child: InkWell(
          onTap: () {
            // Navegación futura aquí
          },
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
