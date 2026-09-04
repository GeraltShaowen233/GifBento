import '../../domain/models/gif_artifact.dart';
import '../models/video_file_selection.dart';

abstract interface class FileService {
  Future<VideoFileSelection?> pickVideo();

  Future<Uri?> saveGif(GifArtifact artifact);
}
