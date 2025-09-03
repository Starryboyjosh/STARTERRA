import 'package:flutter/material.dart';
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
          bodyLarge: TextStyle(fontSize: 18 * config.fontScale),
          bodyMedium: TextStyle(fontSize: 16 * config.fontScale),
          titleLarge: TextStyle(fontSize: 24 * config.fontScale),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: config.accentColor,
          brightness: config.darkMode ? Brightness.dark : Brightness.light,
        ),
      ),
      home: const DesktopHomeView(),
    );
  }
}