import 'dart:io';
import 'package:flutter/material.dart';
import 'desktop_home_view.dart';
import 'mobile_home_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  bool get isMobile => Platform.isAndroid || Platform.isIOS;

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return const DesktopHomeView();
    } else if (isMobile) {
      return const MobileHomeView();
    } else {
      return const Scaffold(
        body: Center(child: Text("Plataforma no soportada")),
      );
    }
  }
}
