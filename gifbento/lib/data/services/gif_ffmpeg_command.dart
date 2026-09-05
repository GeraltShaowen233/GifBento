import '../../domain/models/gif_export_options.dart';
import '../models/video_metadata.dart';

List<String> buildGifFfmpegArguments({
  required String input,
  required String output,
  required VideoMetadata metadata,
  required GifExportOptions options,
}) {
  final trimDuration = options.selectedDuration(metadata.duration);
  if (trimDuration <= Duration.zero) throw StateError('结束时间必须晚于开始时间。');

  final crop = options.crop.pixelRectFor(metadata.width, metadata.height);
  final outputSize = options.outputSize(metadata.width, metadata.height);
  final palette = _paletteFilters(options.optimization);
  final filter =
      'crop=${crop.width}:${crop.height}:${crop.x}:${crop.y},'
      'fps=${options.framesPerSecond},'
      'scale=${outputSize.width}:${outputSize.height}:flags=lanczos,'
      'split[source][palette_input];'
      '[palette_input]${palette.generator}[palette];'
      '[source][palette]${palette.use}';

  return <String>[
    '-y',
    '-ss',
    _formatSeconds(options.trimStart),
    '-i',
    input,
    '-t',
    _formatSeconds(trimDuration),
    '-filter_complex',
    filter,
    '-an',
    '-loop',
    '0',
    output,
  ];
}

({String generator, String use}) _paletteFilters(GifOptimization optimization) {
  return switch (optimization) {
    GifOptimization.compact => (
      generator: 'palettegen=stats_mode=diff:max_colors=96:reserve_transparent=0',
      use: 'paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle',
    ),
    GifOptimization.balanced => (
      generator: 'palettegen=stats_mode=diff:max_colors=192:reserve_transparent=0',
      use: 'paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle',
    ),
    GifOptimization.highQuality => (
      generator: 'palettegen=stats_mode=diff:max_colors=256:reserve_transparent=0',
      use: 'paletteuse=dither=sierra2_4a:diff_mode=rectangle',
    ),
  };
}

String _formatSeconds(Duration duration) {
  return (duration.inMicroseconds / Duration.microsecondsPerSecond).toStringAsFixed(3);
}
