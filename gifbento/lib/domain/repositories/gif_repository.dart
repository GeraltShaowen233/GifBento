import '../models/gif_artifact.dart';
import '../models/gif_export_options.dart';
import '../models/video_source.dart';

abstract interface class GifRepository {
  bool get isSupported;

  Future<VideoSource?> pickVideo();

  Future<GifArtifact> exportGif({
    required VideoSource source,
    required GifExportOptions options,
    required void Function(double progress) onProgress,
  });

  Future<Uri?> saveGif(GifArtifact artifact);

  Future<void> cancelExport();
}
