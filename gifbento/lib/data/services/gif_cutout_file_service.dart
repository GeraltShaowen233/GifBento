import '../../domain/models/gif_artifact.dart';
import '../models/gif_file_selection.dart';

abstract interface class GifCutoutFileService {
  Future<GifFileSelection?> pickGif();

  Future<Uri?> saveGif(GifArtifact artifact);
}
