import 'package:flutter/material.dart';

class AppConfig extends ChangeNotifier {
  double fontScale;
  Color accentColor;
  bool darkMode;

  AppConfig({
    this.fontScale = 1.0,
    this.accentColor = const Color(0xFF00FFB0),
    this.darkMode = false,
  });

  void setFontScale(double scale) {
    fontScale = scale;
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