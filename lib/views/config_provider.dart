import 'package:flutter/material.dart';
import '../config/app_config.dart';

class ConfigProvider extends InheritedNotifier<AppConfig> {
  const ConfigProvider({
    super.key,
    required AppConfig config,
    required super.child, // Changed to super.child
  }) : super(notifier: config);

  static AppConfig of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<ConfigProvider>();
    return provider!.notifier!;
  }

  @override
  bool updateShouldNotify(ConfigProvider oldWidget) => true;
}
