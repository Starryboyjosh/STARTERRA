import 'package:flutter/material.dart';
import '../config/app_config.dart';

class ConfigProvider extends InheritedNotifier<AppConfig> {
  const ConfigProvider({
    super.key,
    required AppConfig config,
    required Widget child,
  }) : super(notifier: config, child: child);

  static AppConfig of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<ConfigProvider>();
    return provider!.notifier!;
  }

  @override
  bool updateShouldNotify(ConfigProvider oldWidget) => true;
}
