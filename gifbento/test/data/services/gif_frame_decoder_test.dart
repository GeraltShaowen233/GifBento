import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/data/models/gif_file_selection.dart';
import 'package:gifbento/data/services/gif_frame_decoder.dart';

void main() {
  test('does not impose a frame limit by default', () {
    expect(const GifFrameDecoder().maximumFrames, isNull);
  });

  test('decodes a GIF into a PNG frame for local segmentation', () async {
    final selection = GifFileSelection(
      name: 'pixel.gif',
      bytes: base64Decode('R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw=='),
    );

    final source = await const GifFrameDecoder().decode(selection);

    expect(source.name, 'pixel.gif');
    expect(source.width, 1);
    expect(source.height, 1);
    expect(source.totalFrameCount, 1);
    expect(source.frames, hasLength(1));
    expect(source.frames.single.pngBytes, isNotEmpty);
  });
}
