import 'package:flutter/widgets.dart';

import 'app.dart';
import 'data/repositories/gif_repository_impl.dart';
import 'data/repositories/gif_cutout_repository_impl.dart';
import 'data/repositories/access_repository_impl.dart';
import 'data/services/file_service_provider.dart';
import 'data/services/cutout_gif_export_service_provider.dart';
import 'data/services/gif_cutout_file_service_provider.dart';
import 'data/services/gif_frame_decoder.dart';
import 'data/services/interactive_segmentation_service_provider.dart';
import 'data/services/media_processing_service_provider.dart';
import 'data/services/purchase_service.dart';
import 'data/services/usage_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = GifRepositoryImpl(
    createFileService(),
    createMediaProcessingService(),
  );
  final segmentationService = createInteractiveSegmentationService();
  final cutoutRepository = GifCutoutRepositoryImpl(
    createGifCutoutFileService(),
    const GifFrameDecoder(),
    segmentationService,
    createCutoutGifExportService(segmentationService),
  );
  final accessRepository = AccessRepositoryImpl(
    SharedPreferencesUsageStorage(),
    StorePurchaseService(),
  );
  await accessRepository.initialize().timeout(
    const Duration(seconds: 2),
    onTimeout: () {},
  );
  runApp(
    GifBentoApp(
      repository: repository,
      cutoutRepository: cutoutRepository,
      accessRepository: accessRepository,
    ),
  );
}
