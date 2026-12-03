import 'dart:typed_data';

class GifCutoutFrame {
  const GifCutoutFrame({required this.pngBytes, required this.duration});

  final Uint8List pngBytes;
  final Duration duration;
}

class GifCutoutSource {
  const GifCutoutSource({
    required this.name,
    required this.byteLength,
    required this.width,
    required this.height,
    required this.totalFrameCount,
    required this.frames,
    required this.originalBytes,
  });

  final String name;
  final int byteLength;
  final int width;
  final int height;
  final int totalFrameCount;
  final List<GifCutoutFrame> frames;
  final Uint8List originalBytes;

  bool get isTruncated => frames.length < totalFrameCount;
}
