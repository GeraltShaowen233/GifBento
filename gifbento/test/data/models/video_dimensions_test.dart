import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/data/models/video_dimensions.dart';

void main() {
  group('resolveDisplayDimensions', () {
    test('swaps encoded dimensions for a display-matrix rotation', () {
      final dimensions = resolveDisplayDimensions(
        encodedWidth: 1920,
        encodedHeight: 1080,
        properties: <String, Object>{
          'side_data_list': <Object>[
            <String, Object>{'side_data_type': 'Display Matrix', 'rotation': -90.0},
          ],
        },
      );

      expect(dimensions, (width: 1080, height: 1920));
    });

    test('reads legacy rotate tags stored as strings', () {
      final dimensions = resolveDisplayDimensions(
        encodedWidth: 1920,
        encodedHeight: 1080,
        properties: <String, Object>{
          'tags': <String, Object>{'rotate': '90'},
        },
      );

      expect(dimensions, (width: 1080, height: 1920));
    });

    test('uses portrait display aspect ratio when rotation data is absent', () {
      final dimensions = resolveDisplayDimensions(
        encodedWidth: 1920,
        encodedHeight: 1080,
        displayAspectRatio: '9:16',
      );

      expect(dimensions, (width: 1080, height: 1920));
    });

    test('keeps ordinary landscape dimensions unchanged', () {
      final dimensions = resolveDisplayDimensions(
        encodedWidth: 1920,
        encodedHeight: 1080,
        displayAspectRatio: '16:9',
      );

      expect(dimensions, (width: 1920, height: 1080));
    });
  });
}
