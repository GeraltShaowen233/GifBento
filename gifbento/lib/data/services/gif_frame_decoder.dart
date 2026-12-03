import 'dart:ui' as ui;

import '../../domain/models/gif_cutout_source.dart';
import '../models/gif_file_selection.dart';

class GifFrameDecoder {
  const GifFrameDecoder({this.maximumFrames});

  final int? maximumFrames;

  Future<GifCutoutSource> decode(GifFileSelection selection) async {
    final codec = await ui.instantiateImageCodec(selection.bytes);
    try {
      final totalFrameCount = codec.frameCount;
      if (totalFrameCount <= 0) throw StateError('GIF 中没有可用画面。');
      final frames = <GifCutoutFrame>[];
      var width = 0;
      var height = 0;
      final limit = maximumFrames;
      final count = limit == null ? totalFrameCount : totalFrameCount.clamp(1, limit);
      for (var index = 0; index < count; index++) {
        final frame = await codec.getNextFrame();
        width = frame.image.width;
        height = frame.image.height;
        final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.png);
        frame.image.dispose();
        if (byteData == null) throw StateError('无法转换 GIF 画面。');
        frames.add(
          GifCutoutFrame(
            pngBytes: byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
            duration: frame.duration,
          ),
        );
      }
      return GifCutoutSource(
        name: selection.name,
        byteLength: selection.bytes.length,
        width: width,
        height: height,
        totalFrameCount: totalFrameCount,
        frames: List.unmodifiable(frames),
        originalBytes: selection.bytes,
      );
    } finally {
      codec.dispose();
    }
  }
}
