import '../models/cutout_segmentation_result.dart';
import '../models/gif_artifact.dart';
import '../models/gif_cutout_point.dart';
import '../models/gif_cutout_source.dart';

abstract interface class GifCutoutRepository {
  bool get isSupported;
  String get modelName;

  Future<GifCutoutSource?> pickGif();

  Future<CutoutSegmentationResult> segment({
    required int frameIndex,
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  });

  Future<void> generateAllFrames({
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

  Future<GifArtifact> exportCutoutGif({
    required void Function(double progress) onProgress,
  });

  Future<void> cancelExport();

  Future<Uri?> saveGif(GifArtifact artifact);

  Future<void> dispose();
}

class CutoutExportCancelledException implements Exception {
  const CutoutExportCancelledException();
}
