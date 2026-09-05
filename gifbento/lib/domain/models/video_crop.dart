class VideoCrop {
  const VideoCrop({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  }) : assert(left >= 0 && top >= 0 && width > 0 && height > 0),
       assert(left + width <= 1.000001 && top + height <= 1.000001);

  const VideoCrop.full() : left = 0, top = 0, width = 1, height = 1;

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;

  bool get isFull => left == 0 && top == 0 && width == 1 && height == 1;

  ({int x, int y, int width, int height}) pixelRectFor(
    int sourceWidth,
    int sourceHeight,
  ) {
    final x = (left * sourceWidth).round().clamp(0, sourceWidth - 2);
    final y = (top * sourceHeight).round().clamp(0, sourceHeight - 2);
    final pixelWidth = (width * sourceWidth).round().clamp(2, sourceWidth - x);
    final pixelHeight = (height * sourceHeight).round().clamp(2, sourceHeight - y);
    return (x: x, y: y, width: pixelWidth, height: pixelHeight);
  }

  @override
  bool operator ==(Object other) {
    return other is VideoCrop &&
        left == other.left &&
        top == other.top &&
        width == other.width &&
        height == other.height;
  }

  @override
  int get hashCode => Object.hash(left, top, width, height);
}
