import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'views/desktop_home_view.dart';
import 'config/config_provider.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ConfigProvider.of(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'STARTERRA',
      theme: ThemeData(
        brightness: config.darkMode ? Brightness.dark : Brightness.light,
        primaryColor: config.accentColor,
        fontFamily: 'Century_Gothic',
        textTheme: TextTheme(
          bodyLarge: TextStyle(
            fontSize: 18 * config.fontScale,
            color: config.textColor,
          ),
          bodyMedium: TextStyle(
            fontSize: 16 * config.fontScale,
            color: config.textColor,
          ),
          titleLarge: TextStyle(
            fontSize: 24 * config.fontScale,
            color: config.textColor,
          ),
          // Aplica el color a todos los estilos
          displayLarge: TextStyle(color: config.textColor),
          displayMedium: TextStyle(color: config.textColor),
          displaySmall: TextStyle(color: config.textColor),
          headlineMedium: TextStyle(color: config.textColor),
          headlineSmall: TextStyle(color: config.textColor),
          titleMedium: TextStyle(color: config.textColor),
          titleSmall: TextStyle(color: config.textColor),
          bodySmall: TextStyle(color: config.textColor),
          labelLarge: TextStyle(color: config.textColor),
          labelSmall: TextStyle(color: config.textColor),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: config.accentColor,
          brightness: config.darkMode ? Brightness.dark : Brightness.light,
        ).copyWith(
          onPrimary: config.textColor,
          onSurface: config.textColor,
          onBackground: config.textColor,
        ),
      ),
      home: const DesktopHomeView(),
    );
  }
}
