import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_cutout_point.dart';
import 'package:gifbento/domain/use_cases/shift_cutout_points.dart';

void main() {
  test('moves prompts with the tracked mask center and clamps them to the frame', () {
    const shift = ShiftCutoutPoints();
    const points = [
      GifCutoutPoint(x: 0.8, y: 0.1, isForeground: true),
      GifCutoutPoint(x: 0.2, y: 0.9, isForeground: false),
    ];

    final shifted = shift(points, deltaX: 0.3, deltaY: -0.2);

    expect(shifted[0].x, 1);
    expect(shifted[0].y, 0);
    expect(shifted[0].isForeground, isTrue);
    expect(shifted[1].x, closeTo(0.5, 0.0001));
    expect(shifted[1].y, closeTo(0.7, 0.0001));
    expect(shifted[1].isForeground, isFalse);
  });
}
