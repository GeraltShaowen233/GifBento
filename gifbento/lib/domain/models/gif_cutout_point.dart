class GifCutoutPoint {
  const GifCutoutPoint({required this.x, required this.y, required this.isForeground})
    : assert(x >= 0 && x <= 1),
      assert(y >= 0 && y <= 1);

  final double x;
  final double y;
  final bool isForeground;
}
