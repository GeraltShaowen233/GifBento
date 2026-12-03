import '../models/gif_cutout_point.dart';

class ShiftCutoutPoints {
  const ShiftCutoutPoints();

  List<GifCutoutPoint> call(
    List<GifCutoutPoint> points, {
    required double deltaX,
    required double deltaY,
  }) => List.unmodifiable(
    points.map(
      (point) => GifCutoutPoint(
        x: (point.x + deltaX).clamp(0, 1),
        y: (point.y + deltaY).clamp(0, 1),
        isForeground: point.isForeground,
      ),
    ),
  );
}
