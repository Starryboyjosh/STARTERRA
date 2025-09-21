// lib/models/map_data.dart

class MapData {
  final String imagePath;
  final double resolution;
  final List<double> origin;

  MapData({
    required this.imagePath,
    required this.resolution,
    required this.origin,
  });
}
