import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../config/config_provider.dart';
import '../config/app_config.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final fontScale = (screenWidth / 1200).clamp(
      AppConfig.minFontScale,
      AppConfig.maxFontScale,
    );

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
                labelTypes:
                    const [], // Replaced showLabel with empty labelTypes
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
        title: Text(
          'Configuración',
          style: TextStyle(fontSize: 22 * fontScale, color: config.textColor),
        ),
        backgroundColor: config.accentColor,
        foregroundColor: config.textColor,
        toolbarHeight: 56 * fontScale,
      ),
      body: Padding(
        padding: EdgeInsets.all(24 * fontScale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(
                'Color de la interfaz',
                style: TextStyle(
                  fontSize: 18 * fontScale,
                  color: config.textColor,
                ),
              ),
              trailing: CircleAvatar(backgroundColor: config.accentColor),
              onTap: () => pickColor(config.accentColor, config.setAccentColor),
            ),
            ListTile(
              title: Text(
                'Color de las letras',
                style: TextStyle(color: config.textColor),
              ),
              trailing: CircleAvatar(backgroundColor: config.textColor),
              onTap: () => pickColor(config.textColor, config.setTextColor),
            ),
            ListTile(
              title: Text(
                'Modo oscuro',
                style: TextStyle(color: config.textColor),
              ),
              trailing: Switch(
                value: config.darkMode,
                onChanged: (_) => config.toggleDarkMode(),
                activeColor: config.accentColor,
              ),
            ),
            ListTile(
              title: Text(
                'Tamaño de fuente',
                style: TextStyle(color: config.textColor),
              ),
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
