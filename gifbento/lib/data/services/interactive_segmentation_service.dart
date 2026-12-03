import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';

abstract interface class InteractiveSegmentationService {
  bool get isSupported;
  String get modelName;

  Future<CutoutSegmentationResult> segment({
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  });

  Future<void> dispose();
}
