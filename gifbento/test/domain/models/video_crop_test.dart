import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/video_crop.dart';

void main() {
  test('converts a normalized crop to source pixels', () {
    const crop = VideoCrop(left: 0.25, top: 0.1, width: 0.5, height: 0.8);

    expect(
      crop.pixelRectFor(1080, 1920),
      (x: 270, y: 192, width: 540, height: 1536),
    );
  });

  test('full crop preserves the complete source frame', () {
    expect(
      const VideoCrop.full().pixelRectFor(1920, 1080),
      (x: 0, y: 0, width: 1920, height: 1080),
    );
  });
}
