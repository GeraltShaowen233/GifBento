import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';
import '../../domain/repositories/gif_cutout_repository.dart';
import '../services/gif_cutout_file_service.dart';
import '../services/cutout_gif_export_service.dart';
import '../services/gif_frame_decoder.dart';
import '../services/interactive_segmentation_service.dart';

class GifCutoutRepositoryImpl implements GifCutoutRepository {
  const GifCutoutRepositoryImpl(
    this._fileService,
    this._decoder,
    this._segmentationService,
    this._exportService,
  );

  final GifCutoutFileService _fileService;
  final GifFrameDecoder _decoder;
  final InteractiveSegmentationService _segmentationService;
  final CutoutGifExportService _exportService;

  @override
  bool get isSupported => _segmentationService.isSupported;

  @override
  String get modelName => _segmentationService.modelName;

  @override
  Future<GifCutoutSource?> pickGif() async {
    await _exportService.clear();
    final selection = await _fileService.pickGif();
    return selection == null ? null : _decoder.decode(selection);
  }

  @override
  Future<CutoutSegmentationResult> segment({
    required int frameIndex,
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  }) async {
    final result = await _segmentationService.segment(frame: frame, points: points);
    await _exportService.updateFrame(frameIndex, result.cutoutPngBytes);
    return result;
  }

  @override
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
  }) => _exportService.generateDraft(
    source: source,
    referenceFrameIndex: referenceFrameIndex,
    framePoints: framePoints,
    confirmedResults: confirmedResults,
    onProgress: onProgress,
    onFrameProcessed: onFrameProcessed,
  );

  @override
  Future<GifArtifact> exportCutoutGif({
    required void Function(double progress) onProgress,
  }) => _exportService.exportDraft(onProgress: onProgress);

  @override
  Future<void> cancelExport() => _exportService.cancel();

  @override
  Future<Uri?> saveGif(GifArtifact artifact) => _fileService.saveGif(artifact);

  @override
  Future<void> dispose() async {
    await _exportService.clear();
    await _segmentationService.dispose();
  }
}
