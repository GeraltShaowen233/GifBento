import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';
import 'interactive_segmentation_service.dart';

InteractiveSegmentationService createInteractiveSegmentationService() =>
    StubInteractiveSegmentationService();

class StubInteractiveSegmentationService implements InteractiveSegmentationService {
  @override
  bool get isSupported => false;

  @override
  String get modelName => 'MediaPipe Magic Touch INT8';

  @override
  Future<CutoutSegmentationResult> segment({
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  }) {
    throw UnsupportedError('技术验证目前仅接入 Android。');
  }

  @override
  Future<void> dispose() async {}
}
