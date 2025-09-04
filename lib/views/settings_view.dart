import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);

    void pickColor(Color currentColor, Function(Color) onColorChanged) {
      showDialog(
        context: context,
        builder: (context) {
          Color tempColor = currentColor;
          return AlertDialog(
            title: const Text('Selecciona un color'),
            content: SingleChildScrollView(
              child: ColorPicker(
                pickerColor: tempColor,
                onColorChanged: (color) => tempColor = color,
                enableAlpha: false,
                showLabel: true,
              ),
            ),
            actions: [
              TextButton(
                child: const Text('Cancelar'),
                onPressed: () => Navigator.of(context).pop(),
              ),
              ElevatedButton(
                child: const Text('Aceptar'),
                onPressed: () {
                  onColorChanged(tempColor);
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: config.accentColor,
        foregroundColor: config.textColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: const Text('Color de la interfaz'),
              trailing: CircleAvatar(backgroundColor: config.accentColor),
              onTap: () => pickColor(config.accentColor, config.setAccentColor),
            ),
            ListTile(
              title: const Text('Color de las letras'),
              trailing: CircleAvatar(backgroundColor: config.textColor),
              onTap: () => pickColor(config.textColor, config.setTextColor),
            ),
            ListTile(
              title: const Text('Modo oscuro'),
              trailing: Switch(
                value: config.darkMode,
                onChanged: (_) => config.toggleDarkMode(),
                activeColor: config.accentColor,
              ),
            ),
            ListTile(
              title: const Text('Tamaño de fuente'),
              subtitle: Slider(
                value: config.fontScale,
                min: AppConfig.minFontScale,
                max: AppConfig.maxFontScale,
                divisions: 7,
                label: config.fontScale.toStringAsFixed(2),
                onChanged: (value) => config.setFontScale(value),
                activeColor: config.accentColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
