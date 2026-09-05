import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/data/models/video_metadata.dart';
import 'package:gifbento/data/services/gif_ffmpeg_command.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
import 'package:gifbento/domain/models/video_crop.dart';

void main() {
  test('builds a trimmed and cropped GIF command', () {
    const metadata = VideoMetadata(
      duration: Duration(seconds: 10),
      width: 1080,
      height: 1920,
      framesPerSecond: 30,
    );
    const options = GifExportOptions(
      framesPerSecond: 12,
      scaleDivisor: 2,
      trimStart: Duration(milliseconds: 1500),
      trimEnd: Duration(milliseconds: 4500),
      crop: VideoCrop(left: 0.25, top: 0.1, width: 0.5, height: 0.8),
    );

    final arguments = buildGifFfmpegArguments(
      input: 'input.mp4',
      output: 'output.gif',
      metadata: metadata,
      options: options,
    );

    expect(arguments, containsAllInOrder(<String>['-ss', '1.500', '-i', 'input.mp4']));
    expect(arguments, containsAllInOrder(<String>['-t', '3.000', '-filter_complex']));
    final filter = arguments[arguments.indexOf('-filter_complex') + 1];
    expect(filter, contains('crop=540:1536:270:192'));
    expect(filter, contains('fps=12'));
    expect(filter, contains('scale=270:768'));
    expect(filter, contains('max_colors=192'));
    expect(filter, contains('dither=bayer:bayer_scale=3'));
  });

  test('uses distinct palette strategies for compact and high quality GIFs', () {
    const metadata = VideoMetadata(
      duration: Duration(seconds: 2),
      width: 640,
      height: 360,
      framesPerSecond: 30,
    );

    String filterFor(GifOptimization optimization) {
      final arguments = buildGifFfmpegArguments(
        input: 'input.mp4',
        output: 'output.gif',
        metadata: metadata,
        options: GifExportOptions(optimization: optimization),
      );
      return arguments[arguments.indexOf('-filter_complex') + 1];
    }

    final compact = filterFor(GifOptimization.compact);
    final highQuality = filterFor(GifOptimization.highQuality);
    expect(compact, contains('max_colors=96'));
    expect(compact, contains('bayer_scale=5'));
    expect(highQuality, contains('max_colors=256'));
    expect(highQuality, contains('dither=sierra2_4a'));
  });
}
