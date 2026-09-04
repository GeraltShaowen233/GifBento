import '../models/gif_export_options.dart';
import '../models/gif_size_estimate.dart';
import '../models/video_source.dart';

class EstimateGifSize {
  const EstimateGifSize();

  GifSizeEstimate call(VideoSource source, GifExportOptions options) {
    final size = options.outputSizeFor(source);
    final durationSeconds = source.duration.inMilliseconds / 1000;
    final pixelFrames = size.width * size.height * options.framesPerSecond * durationSeconds;

    // GIF compression varies heavily with motion and colour complexity. The
    // range is deliberately broad and is more honest than a single value.
    final midpoint = pixelFrames * 0.115;
    return GifSizeEstimate(
      lowerBytes: (midpoint * 0.58).round().clamp(1024, 1 << 40),
      upperBytes: (midpoint * 1.55).round().clamp(2048, 1 << 40),
    );
  }
}
