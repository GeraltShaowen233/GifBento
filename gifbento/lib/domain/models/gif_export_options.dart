import 'video_source.dart';

class GifExportOptions {
  const GifExportOptions({this.framesPerSecond = 12, this.longEdge = 720});

  final int framesPerSecond;

  /// The longest output edge in pixels. Null keeps the original dimensions.
  final int? longEdge;

  GifExportOptions copyWith({int? framesPerSecond, int? longEdge, bool keepOriginal = false}) {
    return GifExportOptions(
      framesPerSecond: framesPerSecond ?? this.framesPerSecond,
      longEdge: keepOriginal ? null : longEdge ?? this.longEdge,
    );
  }

  ({int width, int height}) outputSizeFor(VideoSource source) {
    return outputSize(source.width, source.height);
  }

  ({int width, int height}) outputSize(int sourceWidth, int sourceHeight) {
    final targetLongEdge = longEdge;
    if (targetLongEdge == null || targetLongEdge >= _longest(sourceWidth, sourceHeight)) {
      return (width: sourceWidth, height: sourceHeight);
    }

    final scale = targetLongEdge / _longest(sourceWidth, sourceHeight);
    return (
      width: _evenDimension(sourceWidth * scale),
      height: _evenDimension(sourceHeight * scale),
    );
  }

  static int _longest(int width, int height) => width > height ? width : height;

  static int _evenDimension(double value) {
    final rounded = value.round().clamp(2, 100000);
    return rounded.isEven ? rounded : rounded - 1;
  }
}
