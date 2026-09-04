import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_export_options.dart';
import '../models/video_file_selection.dart';
import '../models/video_metadata.dart';

typedef ExportProgressCallback = void Function(double progress);

class ExportCancelledException implements Exception {
  const ExportCancelledException();
}

abstract interface class MediaProcessingService {
  bool get isSupported;

  Future<VideoMetadata> probe(VideoFileSelection selection);

  Future<GifArtifact> exportGif({
    required VideoFileSelection selection,
    required VideoMetadata metadata,
    required GifExportOptions options,
    required ExportProgressCallback onProgress,
  });

  Future<void> cancelExport();
}
