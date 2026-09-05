import '../models/gif_export_options.dart';
import '../models/gif_size_estimate.dart';
import '../models/video_source.dart';

class EstimateGifSize {
  const EstimateGifSize();

  GifSizeEstimate call(VideoSource source, GifExportOptions options) {
    final size = options.outputSizeFor(source);
    final durationSeconds = options.selectedDuration(source.duration).inMilliseconds / 1000;
    final pixelFrames = size.width * size.height * options.framesPerSecond * durationSeconds;

    final factors = switch (options.optimization) {
      GifOptimization.compact => (lower: 0.10, upper: 0.38),
      GifOptimization.balanced => (lower: 0.18, upper: 0.68),
      GifOptimization.highQuality => (lower: 0.30, upper: 1.10),
    };

    // Motion and fine texture can vary GIF compression substantially. Each
    // range is calibrated for its palette size and dithering strategy.
    return GifSizeEstimate(
      lowerBytes: (pixelFrames * factors.lower).round().clamp(1024, 1 << 40),
      upperBytes: (pixelFrames * factors.upper).round().clamp(2048, 1 << 40),
    );
  }
}
