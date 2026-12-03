import 'dart:typed_data';

import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';
import 'cutout_gif_export_service.dart';
import 'interactive_segmentation_service.dart';

CutoutGifExportService createPlatformCutoutGifExportService(
  InteractiveSegmentationService segmentationService,
) => const StubCutoutGifExportService();

class StubCutoutGifExportService implements CutoutGifExportService {
  const StubCutoutGifExportService();

  @override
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
  }) => throw UnsupportedError('当前平台暂不支持透明 GIF 导出。');

  @override
  Future<GifArtifact> exportDraft({required void Function(double progress) onProgress}) =>
      throw UnsupportedError('当前平台暂不支持透明 GIF 导出。');

  @override
  Future<void> updateFrame(int frameIndex, Uint8List cutoutPngBytes) async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<void> clear() async {}
}
