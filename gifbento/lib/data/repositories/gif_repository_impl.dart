import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_export_options.dart';
import '../../domain/models/video_source.dart';
import '../../domain/repositories/gif_repository.dart';
import '../models/video_file_selection.dart';
import '../models/video_metadata.dart';
import '../services/file_service.dart';
import '../services/media_processing_service.dart';

class GifRepositoryImpl implements GifRepository {
  const GifRepositoryImpl(this._fileService, this._mediaProcessingService);

  final FileService _fileService;
  final MediaProcessingService _mediaProcessingService;

  @override
  bool get isSupported => _mediaProcessingService.isSupported;

  @override
  Future<VideoSource?> pickVideo() async {
    final selection = await _fileService.pickVideo();
    if (selection == null) return null;

    final metadata = await _mediaProcessingService.probe(selection);
    return VideoSource(
      uri: selection.uri,
      name: selection.name,
      duration: metadata.duration,
      width: metadata.width,
      height: metadata.height,
      framesPerSecond: metadata.framesPerSecond,
      byteLength: selection.byteLength,
    );
  }

  @override
  Future<GifArtifact> exportGif({
    required VideoSource source,
    required GifExportOptions options,
    required void Function(double progress) onProgress,
  }) {
    return _mediaProcessingService.exportGif(
      selection: VideoFileSelection(
        uri: source.uri,
        name: source.name,
        byteLength: source.byteLength,
      ),
      metadata: VideoMetadata(
        duration: source.duration,
        width: source.width,
        height: source.height,
        framesPerSecond: source.framesPerSecond,
      ),
      options: options,
      onProgress: onProgress,
    );
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) => _fileService.saveGif(artifact);

  @override
  Future<void> cancelExport() => _mediaProcessingService.cancelExport();
}
