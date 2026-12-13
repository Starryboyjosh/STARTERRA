import 'package:flutter/material.dart';

class AppConfig extends ChangeNotifier {
  double fontScale;
  Color accentColor;
  Color textColor;
  bool darkMode;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.5;

  AppConfig({
    this.fontScale = 0.9,
    this.accentColor = const Color(0xFF00FFB0),
    this.textColor = const Color.fromARGB(255, 0, 0, 0),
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
    textColor = color;
    notifyListeners();
  }

  void toggleDarkMode() {
    darkMode = !darkMode;
    notifyListeners();
  }
}
