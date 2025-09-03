import 'package:flutter/material.dart';

class AppConfig extends ChangeNotifier {
  double fontScale;
  Color accentColor;
  bool darkMode;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.5; // Limite superior recomendado

  AppConfig({
    this.fontScale = 1.0,
    this.accentColor = const Color(0xFF00FFB0),
    this.darkMode = false,
  });

  void setFontScale(double scale) {
    // Limita el valor para evitar desbordamiento
    fontScale = scale.clamp(minFontScale, maxFontScale);
    notifyListeners();
  }

  void setAccentColor(Color color) {
    accentColor = color;
    notifyListeners();
  }

  void toggleDarkMode() {
    darkMode = !darkMode;
    notifyListeners();
  }
}