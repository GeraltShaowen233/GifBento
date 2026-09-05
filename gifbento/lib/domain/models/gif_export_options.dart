import 'video_crop.dart';
import 'video_source.dart';

enum GifOptimization { compact, balanced, highQuality }

class GifExportOptions {
  const GifExportOptions({
    this.framesPerSecond = 12,
    this.scaleDivisor = 1,
    this.customWidth,
    this.customHeight,
    this.trimStart = Duration.zero,
    this.trimEnd,
    this.crop = const VideoCrop.full(),
    this.optimization = GifOptimization.balanced,
  }) : assert((customWidth == null) == (customHeight == null)),
       assert(scaleDivisor == 1 || scaleDivisor == 2 || scaleDivisor == 4 || scaleDivisor == 8);

  final int framesPerSecond;

  /// Divides the cropped frame dimensions by 1, 2, 4, or 8.
  final int scaleDivisor;

  /// Exact output dimensions. When set, these take precedence over [scaleDivisor].
  final int? customWidth;
  final int? customHeight;
  final Duration trimStart;
  final Duration? trimEnd;
  final VideoCrop crop;
  final GifOptimization optimization;

  bool get usesCustomSize => customWidth != null && customHeight != null;

  GifExportOptions copyWith({
    int? framesPerSecond,
    int? scaleDivisor,
    int? customWidth,
    int? customHeight,
    bool clearCustomSize = false,
    Duration? trimStart,
    Duration? trimEnd,
    bool useFullDuration = false,
    VideoCrop? crop,
    GifOptimization? optimization,
  }) {
    return GifExportOptions(
      framesPerSecond: framesPerSecond ?? this.framesPerSecond,
      scaleDivisor: scaleDivisor ?? this.scaleDivisor,
      customWidth: clearCustomSize ? null : customWidth ?? this.customWidth,
      customHeight: clearCustomSize ? null : customHeight ?? this.customHeight,
      trimStart: trimStart ?? this.trimStart,
      trimEnd: useFullDuration ? null : trimEnd ?? this.trimEnd,
      crop: crop ?? this.crop,
      optimization: optimization ?? this.optimization,
    );
  }

  Duration effectiveTrimEnd(Duration sourceDuration) {
    final requestedEnd = trimEnd ?? sourceDuration;
    return requestedEnd > sourceDuration ? sourceDuration : requestedEnd;
  }

  Duration selectedDuration(Duration sourceDuration) {
    final end = effectiveTrimEnd(sourceDuration);
    return end > trimStart ? end - trimStart : Duration.zero;
  }

  ({int width, int height}) outputSizeFor(VideoSource source) {
    return outputSize(source.width, source.height);
  }

  ({int width, int height}) outputSize(int sourceWidth, int sourceHeight) {
    if (usesCustomSize) {
      return (
        width: customWidth!.clamp(2, 8192),
        height: customHeight!.clamp(2, 8192),
      );
    }
    final cropped = crop.pixelRectFor(sourceWidth, sourceHeight);
    return (
      width: _scaledDimension(cropped.width, scaleDivisor),
      height: _scaledDimension(cropped.height, scaleDivisor),
    );
  }

  static int _scaledDimension(int value, int divisor) => (value / divisor).round().clamp(2, 100000);
}
