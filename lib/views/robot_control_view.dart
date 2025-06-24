import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ManualControlView extends StatefulWidget {
  const ManualControlView({super.key});

  @override
  State<ManualControlView> createState() => _ManualControlViewState();
}

class _ManualControlViewState extends State<ManualControlView> {
  String _movimiento = 'Quieto';
  bool _taladroActivo = false;
  bool _compartimentoAbierto = false;
  final FocusNode _focusNode = FocusNode();

  bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    if (_isDesktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
  }

  void _handleKey(RawKeyEvent event) {
    if (!_isDesktop) return;

    if (event is RawKeyDownEvent) {
      switch (event.logicalKey.keyLabel.toLowerCase()) {
        case 'w':
          _setMovimiento('Avanzando');
          break;
        case 'a':
          _setMovimiento('Izquierda');
          break;
        case 's':
          _setMovimiento('Retrocediendo');
          break;
        case 'd':
          _setMovimiento('Derecha');
          break;
      }
    } else if (event is RawKeyUpEvent) {
      final key = event.logicalKey.keyLabel.toLowerCase();
      if (['w', 'a', 's', 'd'].contains(key)) {
        _setMovimiento('Quieto');
      }
    }
  }

  void _setMovimiento(String mov) {
    setState(() => _movimiento = mov);
    debugPrint('Movimiento: $mov');
  }

  void _toggleTaladro() {
    setState(() => _taladroActivo = !_taladroActivo);
    debugPrint('Taladro: ${_taladroActivo ? 'Activado' : 'Desactivado'}');
  }

  void _abrirCompartimento() {
    setState(() => _compartimentoAbierto = true);
    debugPrint('Compartimento abierto');
  }

  void _cerrarCompartimento() {
    setState(() => _compartimentoAbierto = false);
    debugPrint('Compartimento cerrado');
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Text(
            'Movimiento: $_movimiento',
            style: const TextStyle(fontSize: 24),
          ),

          // Controles WASD táctiles
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [_controlButton(Icons.arrow_upward, 'Avanzando')],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _controlButton(Icons.arrow_back, 'Izquierda'),
                  const SizedBox(width: 16),
                  _controlButton(Icons.stop, 'Quieto'),
                  const SizedBox(width: 16),
                  _controlButton(Icons.arrow_forward, 'Derecha'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _controlButton(Icons.arrow_downward, 'Retrocediendo'),
                ],
              ),
            ],
          ),

          const SizedBox(height: 32),

          _toggleButton(
            iconOn: Icons.build,
            iconOff: Icons.build_circle,
            active: _taladroActivo,
            labelOn: 'Apagar Taladro',
            labelOff: 'Encender Taladro',
            onTap: _toggleTaladro,
          ),

          const SizedBox(height: 24),

          Text(
            'Compartimento semilla: ${_compartimentoAbierto ? 'ABIERTO' : 'CERRADO'}',
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _abrirCompartimento,
                child: const Text('Abrir'),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                onPressed: _cerrarCompartimento,
                child: const Text('Cerrar'),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Text(
            'MOVIMIENTO WASD SOLAMENTE PARA DESKTOP',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Control Manual 🚜')),
      body:
          _isDesktop
              ? RawKeyboardListener(
                focusNode: _focusNode,
                autofocus: true,
                onKey: _handleKey,
                child: content,
              )
              : content,
    );
  }

  Widget _controlButton(IconData icon, String label) {
    return ElevatedButton(
      onPressed: () => _setMovimiento(label),
      child: Icon(icon, size: 32),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(80, 80),
        textStyle: const TextStyle(fontSize: 20),
      ),
    );
  }

  Widget _toggleButton({
    required IconData iconOn,
    required IconData iconOff,
    required bool active,
    required String labelOn,
    required String labelOff,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(active ? iconOn : iconOff),
      label: Text(active ? labelOn : labelOff),
      style: ElevatedButton.styleFrom(
        backgroundColor: active ? Colors.red : Colors.green,
        minimumSize: const Size(200, 60),
      ),
    );
  }
}
