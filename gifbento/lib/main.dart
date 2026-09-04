import 'package:flutter/widgets.dart';

import 'app.dart';
import 'data/repositories/gif_repository_impl.dart';
import 'data/services/file_service_provider.dart';
import 'data/services/media_processing_service_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = GifRepositoryImpl(
    createFileService(),
    createMediaProcessingService(),
  );
  runApp(GifBentoApp(repository: repository));
}
