import 'cutout_gif_export_service.dart';
import 'cutout_gif_export_service_stub.dart'
    if (dart.library.io) 'cutout_gif_export_service_native.dart';
import 'interactive_segmentation_service.dart';

CutoutGifExportService createCutoutGifExportService(
  InteractiveSegmentationService segmentationService,
) => createPlatformCutoutGifExportService(segmentationService);
