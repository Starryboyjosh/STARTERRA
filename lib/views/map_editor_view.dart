// lib/views/map_editor_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // FIXED: Corrected import path
import '../models/map_data.dart';
import '../services/map_service.dart';
import '../models/task.dart';
import '../services/task_storage.dart';
import '../services/mqtt_robot_service.dart';

class MapEditorView extends StatefulWidget {
  const MapEditorView({super.key});

  @override
  State<MapEditorView> createState() => _MapEditorViewState();
}

class _MapEditorViewState extends State<MapEditorView> {
  final TransformationController _transformationController =
      TransformationController();
  final MapService _mapService = MapService();
  late final Future<MapData> _mapDataFuture;
  late final MQTTRobotService _robotService; // Service for sending commands
  OverlayEntry? _overlayEntry;
  Offset? _selectedMapPoint;

  @override
  void initState() {
    super.initState();
    _mapDataFuture = _mapService.loadMap('mi_mapa');
    // Get the single, shared instance of the robot service from Provider
    _robotService = Provider.of<MQTTRobotService>(context, listen: false);
  }

  @override
  void dispose() {
    _removeContextMenu();
    _transformationController.dispose();
    super.dispose();
  }

  // --- COMMAND AND SCHEDULING FUNCTIONS ---

  /// Sends an immediate "navigate_to" command based on a map tap.
  void _goNow(MapData mapData, Size imageSize) {
    if (_selectedMapPoint == null) return;

    // This is your excellent, correct coordinate transformation logic
    final pixelX = _selectedMapPoint!.dx;
    final pixelY = _selectedMapPoint!.dy;
    final worldX = mapData.origin[0] + (pixelX * mapData.resolution);
    final worldY =
        mapData.origin[1] + ((imageSize.height - pixelY) * mapData.resolution);

    // Send the command via the MQTT service
    _robotService.navigateTo(worldX, worldY);

    _removeContextMenu();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Enviando robot a (${worldX.toStringAsFixed(1)}, ${worldY.toStringAsFixed(1)})'),
          backgroundColor: Colors.blue.shade700,
        ),
      );
    }
  }

  /// NEW: Shows a dialog for the user to manually enter coordinates.
  Future<void> _showCoordinateInputDialog() async {
    final TextEditingController xController = TextEditingController();
    final TextEditingController yController = TextEditingController();

    final result = await showDialog<Map<String, double>>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[850],
        title: const Text('Ir a Coordenada Precisa',
            style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: xController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Coordenada X (metros)',
                labelStyle: TextStyle(color: Colors.greenAccent.shade100),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.greenAccent)),
              ),
            ),
            TextField(
              controller: yController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Coordenada Y (metros)',
                labelStyle: TextStyle(color: Colors.greenAccent.shade100),
                focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.greenAccent)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final double? x = double.tryParse(xController.text);
              final double? y = double.tryParse(yController.text);
              if (x != null && y != null) {
                Navigator.of(context).pop({'x': x, 'y': y});
              }
            },
            child: const Text('Ir'),
          ),
        ],
      ),
    );

    if (result != null && result.containsKey('x') && result.containsKey('y')) {
      final double x = result['x']!;
      final double y = result['y']!;

      _robotService.navigateTo(x, y);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Enviando robot a ($x, $y)'),
            backgroundColor: Colors.blue.shade700,
          ),
        );
      }
    }
  }

  /// Schedules a future task (unchanged from your original code).
  Future<void> _scheduleTaskForPoint(
      String action, MapData mapData, Size imageSize) async {
    if (_selectedMapPoint == null) return;
    _removeContextMenu();

    int? durationDays;
    if (action == 'Plantar') {
      durationDays = await _showDurationDialog();
      if (durationDays == null) return;
    }
    if (!mounted) return;
    final selectedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now().subtract(const Duration(days: 30)),
        lastDate: DateTime.now().add(const Duration(days: 365)));
    if (!mounted || selectedDate == null) return;
    final selectedTime =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (!mounted || selectedTime == null) return;

    final finalDateTime = DateTime(selectedDate.year, selectedDate.month,
        selectedDate.day, selectedTime.hour, selectedTime.minute);
    final pixelX = _selectedMapPoint!.dx;
    final pixelY = _selectedMapPoint!.dy;
    final worldX = mapData.origin[0] + (pixelX * mapData.resolution);
    final worldY =
        mapData.origin[1] + ((imageSize.height - pixelY) * mapData.resolution);

    final newTask = Task(
      type: 'robot',
      title:
          '$action en (${worldX.toStringAsFixed(1)}, ${worldY.toStringAsFixed(1)})',
      time: finalDateTime,
      durationDays: durationDays,
      details: {'world_x': worldX, 'world_y': worldY},
    );

    await TaskStorage.addTask(newTask);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Tarea "$action" programada con éxito.'),
            backgroundColor: Colors.green.shade700),
      );
    }
  }

  // --- UI HELPER FUNCTIONS ---

  // FIXED: Added missing function body
  Future<int?> _showDurationDialog() async {
    TextEditingController controller = TextEditingController();
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duración del Cultivo'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Días para cosechar'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final days = int.tryParse(controller.text);
              Navigator.of(context).pop(days);
            },
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  // FIXED: Added missing function body
  void _showContextMenu(BuildContext context, Offset tapPosition,
      MapData mapData, Size imageSize) {
    _removeContextMenu();
    _selectedMapPoint = tapPosition;
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: tapPosition.dx,
        top: tapPosition.dy,
        child: _buildContextMenu(mapData, imageSize),
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  // FIXED: Added missing function body
  void _removeContextMenu() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  // =================================================================================
  // BUILD METHOD AND WIDGETS
  // =================================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: FutureBuilder<MapData>(
        future: _mapDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return _buildLoadingScreen();
          if (snapshot.hasError)
            return _buildErrorScreen(snapshot.error.toString());
          if (snapshot.hasData) return _buildMapEditor(snapshot.data!);
          return _buildErrorScreen("Ocurrió un error inesperado.");
        },
      ),
    );
  }

  Widget _buildMapEditor(MapData mapData) {
    Size? imageSize;
    final image = Image.asset(mapData.imagePath);
    image.image.resolve(const ImageConfiguration()).addListener(
      ImageStreamListener((ImageInfo info, bool _) {
        imageSize =
            Size(info.image.width.toDouble(), info.image.height.toDouble());
      }),
    );

    return Stack(
      children: [
        Positioned.fill(
            child: Image.asset(
                Theme.of(context).brightness == Brightness.dark
                    ? 'lib/assets/osc.jpeg'
                    : 'lib/assets/fond.jpeg',
                fit: BoxFit.cover)),
        Row(
          children: [
            Container(
                width: 240,
                color: Colors.grey[850],
                child:
                    _buildSideMenu()), // Side menu now includes the new button
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 60,
                    color: Colors.grey[850],
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: const Text("Editor de Mapa Interactivo",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: _removeContextMenu,
                      child: InteractiveViewer(
                        transformationController: _transformationController,
                        maxScale: 10,
                        minScale: 0.4,
                        child: GestureDetector(
                          onTapDown: (details) {
                            if (imageSize != null) {
                              final scenePosition = _transformationController
                                  .toScene(details.localPosition);
                              _showContextMenu(
                                  context, scenePosition, mapData, imageSize!);
                            }
                          },
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              image,
                              // This is a placeholder for the robot's real-time position
                              // In a future version, you would update this from the MQTT service
                              const Positioned(
                                left: 300,
                                top: 250,
                                child: Icon(Icons.smart_toy,
                                    color: Colors.greenAccent, size: 36),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContextMenu(MapData mapData, Size imageSize) {
    return Material(
      color: Colors.transparent,
      child: Card(
        elevation: 8.0,
        color: Colors.grey[900]
            ?.withAlpha(230), // FIXED: Replaced deprecated withOpacity
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
                color: Colors.greenAccent
                    .withAlpha(128))), // FIXED: Replaced deprecated withOpacity
        child: SizedBox(
          width: 180,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _contextMenuItem(Icons.directions_run, 'Ir Ahora', () {
                // CORRECTED: This now calls the function that sends the MQTT command
                _goNow(mapData, imageSize);
              }),
              const Divider(height: 1, color: Colors.white24),
              _contextMenuItem(Icons.water_drop, 'Programar Riego', () {
                _scheduleTaskForPoint('Regar', mapData, imageSize);
              }),
              const Divider(height: 1, color: Colors.white24),
              _contextMenuItem(Icons.grass, 'Programar Plantado', () {
                _scheduleTaskForPoint('Plantar', mapData, imageSize);
              }),
            ],
          ),
        ),
      ),
    );
  }

  // FIXED: Added missing function body
  Widget _contextMenuItem(IconData icon, String text, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.greenAccent.shade100, size: 22),
      title: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0),
    );
  }

  Widget _buildSideMenu() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("🛠️ Herramientas",
              style: TextStyle(color: Colors.white70, fontSize: 18)),
          const SizedBox(height: 20),
          _menuButton("Mostrar Posición", Icons.location_searching),

          // === NEW HYBRID FEATURE ===
          // This button opens the manual coordinate entry dialog
          _menuButton("Ir a Coordenada", Icons.my_location,
              onTap: _showCoordinateInputDialog),
          // ==========================

          _menuButton("Zonas de Riego", Icons.spa),
          _menuButton("Explorar SLAM", Icons.radar),
          _menuButton("Guardar Mapa", Icons.save),
          const Spacer(),
          const Divider(color: Colors.white24),
          _menuButton("Volver", Icons.arrow_back,
              onTap: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  // FIXED: Added missing function body
  Widget _menuButton(String label, IconData icon, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ElevatedButton.icon(
        onPressed: onTap ?? () {},
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[700],
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  // FIXED: Added missing function body
  Widget _buildLoadingScreen() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Colors.greenAccent),
          SizedBox(height: 20),
          Text(
            "Cargando mapa interactivo...",
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }

  // FIXED: Added missing function body
  Widget _buildErrorScreen(String error) {
    return Center(
      child: Card(
        color: Colors.red[800],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 48),
              const SizedBox(height: 16),
              const Text(
                "Error al Cargar el Mapa",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error,
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
