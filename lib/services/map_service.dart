// lib/services/map_service.dart

import 'package:flutter/services.dart' show rootBundle;
import 'package:yaml/yaml.dart';
import '../models/map_data.dart';

class MapService {
  Future<MapData> loadMap(String mapName) async {
    // Definimos las rutas exactas que esperamos
    final yamlPath = 'lib/assets/map/$mapName.yaml';

    try {
      print("Intentando cargar YAML desde: $yamlPath");
      final yamlString = await rootBundle.loadString(yamlPath);

      print("YAML cargado exitosamente. Procesando...");
      final doc = loadYaml(yamlString);

      final resolution = doc['resolution'] as double;
      final origin = (doc['origin'] as List).map((e) => e as double).toList();

      final imageName = doc['image'].replaceAll('.pgm', '.png');
      final imagePath = 'lib/assets/map/$imageName';

      print("Ruta de imagen construida: $imagePath");
      // Pequeña verificación para asegurarnos que la imagen también existe
      await rootBundle.load(imagePath);
      print("Verificación de imagen exitosa.");

      return MapData(
        imagePath: imagePath,
        resolution: resolution,
        origin: origin,
      );
    } catch (e) {
      // Este bloque ahora nos dará un error mucho más específico
      print("--- ERROR DETALLADO EN MAPSERVICE ---");
      print("Ocurrió una excepción: ${e.runtimeType}");
      print("Mensaje: $e");
      print("-------------------------------------");
      throw Exception(
        'Error al procesar el mapa. Revisa la Consola de Depuración para ver los detalles técnicos.',
      );
    }
  }
}
