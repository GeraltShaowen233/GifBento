import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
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

  test('preserves aspect ratio and uses even output dimensions', () {
    const options = GifExportOptions(framesPerSecond: 12, longEdge: 720);

    expect(options.outputSizeFor(source), (width: 720, height: 404));
  });

  test('higher frame rate produces a larger estimate', () {
    const estimate = EstimateGifSize();

    final low = estimate(source, const GifExportOptions(framesPerSecond: 8, longEdge: 480));
    final high = estimate(source, const GifExportOptions(framesPerSecond: 24, longEdge: 480));

    expect(low.lowerBytes, lessThan(low.upperBytes));
    expect(high.lowerBytes, greaterThan(low.lowerBytes));
  });
}
