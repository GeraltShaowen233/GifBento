import 'dart:typed_data';

class CutoutSegmentationResult {
  const CutoutSegmentationResult({
    required this.maskPngBytes,
    required this.cutoutPngBytes,
    required this.inferenceDuration,
    required this.modelByteLength,
    required this.processMemoryBytes,
    required this.maskWidth,
    required this.maskHeight,
    this.foregroundCenterX,
    this.foregroundCenterY,
  });

  final Uint8List maskPngBytes;
  final Uint8List cutoutPngBytes;
  final Duration inferenceDuration;
  final int modelByteLength;
  final int processMemoryBytes;
  final int maskWidth;
  final int maskHeight;
  final double? foregroundCenterX;
  final double? foregroundCenterY;
}
