import 'package:flutter/material.dart';

class MobileHomeView extends StatelessWidget {
  const MobileHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modo Móvil")),
      body: const Center(
        child: Text("Vista móvil (tareas, ciclos, notificaciones)"),
      ),
    );
  }
}
