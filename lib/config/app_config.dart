import 'package:flutter/material.dart';

class AppConfig extends ChangeNotifier {
  double fontScale;
  Color accentColor;
  Color textColor; // Nuevo
  bool darkMode;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.5;

  AppConfig({
    this.fontScale = 1.0,
    this.accentColor = const Color(0xFF00FFB0),
    this.textColor = Colors.white, // Nuevo
    this.darkMode = false,
  });

  void setFontScale(double scale) {
    fontScale = scale.clamp(minFontScale, maxFontScale);
    notifyListeners();
  }

  void setAccentColor(Color color) {
    accentColor = color;
    notifyListeners();
  }

  void setTextColor(Color color) {
    // Nuevo
    textColor = color;
    notifyListeners();
  }

  void toggleDarkMode() {
    darkMode = !darkMode;
    notifyListeners();
  }
}
