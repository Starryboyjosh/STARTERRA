import 'package:flutter/material.dart';
import '../config/config_provider.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Configuración', style: TextStyle(fontSize: 24 * config.fontScale)),
        backgroundColor: config.accentColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tamaño de letra', style: TextStyle(fontSize: 20 * config.fontScale)),
            Slider(
              value: config.fontScale,
              min: 0.8,
              max: 2.0,
              divisions: 12,
              label: config.fontScale.toStringAsFixed(2),
              onChanged: (v) => config.setFontScale(v),
            ),
            const SizedBox(height: 32),
            Text('Color principal', style: TextStyle(fontSize: 20 * config.fontScale)),
            Row(
              children: [
                _colorDot(context, Colors.tealAccent, config),
                _colorDot(context, Colors.orangeAccent, config),
                _colorDot(context, Colors.purpleAccent, config),
                _colorDot(context, Colors.greenAccent, config),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Text('Modo oscuro', style: TextStyle(fontSize: 20 * config.fontScale)),
                Switch(
                  value: config.darkMode,
                  onChanged: (_) => config.toggleDarkMode(),
                  activeColor: config.accentColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorDot(BuildContext context, Color color, config) {
    return GestureDetector(
      onTap: () => config.setAccentColor(color),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: config.accentColor == color ? Colors.black : Colors.transparent,
            width: 3,
          ),
        ),
      ),
    );
  }
}