import 'dart:typed_data';

import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';

abstract interface class CutoutGifExportService {
  Future<void> generateDraft({
    required GifCutoutSource source,
    required int referenceFrameIndex,
    required Map<int, List<GifCutoutPoint>> framePoints,
    required Map<int, CutoutSegmentationResult> confirmedResults,
    required void Function(double progress) onProgress,
    required void Function(
      int frameIndex,
      List<GifCutoutPoint> points,
      CutoutSegmentationResult result,
    )
    onFrameProcessed,
  });

  Future<void> updateFrame(int frameIndex, Uint8List cutoutPngBytes);

  Future<GifArtifact> exportDraft({required void Function(double progress) onProgress});

  Future<void> cancel();

  Future<void> clear();
}
