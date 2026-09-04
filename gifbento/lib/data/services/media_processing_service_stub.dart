import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_export_options.dart';
import '../models/video_file_selection.dart';
import '../models/video_metadata.dart';
import 'media_processing_service.dart';

MediaProcessingService createMediaProcessingService() => UnsupportedMediaProcessingService();

class UnsupportedMediaProcessingService implements MediaProcessingService {
  @override
  bool get isSupported => false;

  @override
  Future<void> cancelExport() async {}

  @override
  Future<GifArtifact> exportGif({
    required VideoFileSelection selection,
    required VideoMetadata metadata,
    required GifExportOptions options,
    required ExportProgressCallback onProgress,
  }) {
    throw UnsupportedError('当前版本暂不支持在浏览器中转换视频。');
  }

  @override
  Future<VideoMetadata> probe(VideoFileSelection selection) {
    throw UnsupportedError('当前版本暂不支持在浏览器中读取视频。');
  }
}
