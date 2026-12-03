import '../../domain/models/gif_artifact.dart';
import '../models/gif_file_selection.dart';
import 'gif_cutout_file_service.dart';

GifCutoutFileService createGifCutoutFileService() => StubGifCutoutFileService();

class StubGifCutoutFileService implements GifCutoutFileService {
  @override
  Future<GifFileSelection?> pickGif() {
    throw UnsupportedError('当前平台暂不支持 GIF 技术验证。');
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) {
    throw UnsupportedError('当前平台暂不支持保存透明 GIF。');
  }
}
