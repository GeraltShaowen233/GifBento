import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
import 'package:gifbento/domain/models/video_crop.dart';
import 'package:gifbento/domain/models/video_source.dart';
import 'package:gifbento/domain/use_cases/estimate_gif_size.dart';

void main() {
  final source = VideoSource(
    uri: Uri.file('/video.mp4'),
    name: 'video.mp4',
    duration: Duration(seconds: 10),
    width: 1920,
    height: 1080,
    framesPerSecond: 30,
    byteLength: 1000000,
  );

  test('scales the cropped frame by the selected divisor', () {
    const options = GifExportOptions(framesPerSecond: 12, scaleDivisor: 2);

    expect(options.outputSizeFor(source), (width: 960, height: 540));
  });

  test('higher frame rate produces a larger estimate', () {
    const estimate = EstimateGifSize();

    final low = estimate(source, const GifExportOptions(framesPerSecond: 8, scaleDivisor: 4));
    final high = estimate(source, const GifExportOptions(framesPerSecond: 24, scaleDivisor: 4));

    expect(low.lowerBytes, lessThan(low.upperBytes));
    expect(high.lowerBytes, greaterThan(low.lowerBytes));
  });

  test('supports exact custom output dimensions', () {
    const options = GifExportOptions(customWidth: 600, customHeight: 900);

    expect(options.outputSizeFor(source), (width: 600, height: 900));
  });

  test('uses conservative real-world GIF compression bounds', () {
    const estimate = EstimateGifSize();
    const options = GifExportOptions(
      framesPerSecond: 12,
      customWidth: 720,
      customHeight: 404,
    );
    final result = estimate(source, options);
    final pixelFrames = 720 * 404 * 12 * 10;

    expect(result.lowerBytes, (pixelFrames * 0.18).round());
    expect(result.upperBytes, (pixelFrames * 0.68).round());
  });

  test('estimates progressively larger files for higher quality presets', () {
    const estimate = EstimateGifSize();
    final compact = estimate(
      source,
      const GifExportOptions(optimization: GifOptimization.compact),
    );
    final balanced = estimate(source, const GifExportOptions());
    final highQuality = estimate(
      source,
      const GifExportOptions(optimization: GifOptimization.highQuality),
    );

    expect(compact.upperBytes, lessThan(balanced.upperBytes));
    expect(balanced.upperBytes, lessThan(highQuality.upperBytes));
  });

  test('uses only the selected time range and cropped pixels', () {
    const estimate = EstimateGifSize();
    const full = GifExportOptions(framesPerSecond: 12);
    const edited = GifExportOptions(
      framesPerSecond: 12,
      trimStart: Duration(seconds: 2),
      trimEnd: Duration(seconds: 7),
      crop: VideoCrop(left: 0, top: 0, width: 0.5, height: 1),
    );

    final fullResult = estimate(source, full);
    final editedResult = estimate(source, edited);

    expect(editedResult.upperBytes, closeTo(fullResult.upperBytes * 0.25, 2));
  });

  test('offers exact 1/2, 1/4, and 1/8 output scales', () {
    expect(
      const GifExportOptions(scaleDivisor: 2).outputSizeFor(source),
      (width: 960, height: 540),
    );
    expect(
      const GifExportOptions(scaleDivisor: 4).outputSizeFor(source),
      (width: 480, height: 270),
    );
    expect(
      const GifExportOptions(scaleDivisor: 8).outputSizeFor(source),
      (width: 240, height: 135),
    );
  });
}
