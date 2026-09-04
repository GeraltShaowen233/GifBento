import '../../domain/models/gif_artifact.dart';
import '../models/video_file_selection.dart';
import 'file_service.dart';

FileService createFileService() => UnsupportedFileService();

class UnsupportedFileService implements FileService {
  @override
  Future<VideoFileSelection?> pickVideo() {
    throw UnsupportedError('当前版本暂不支持在浏览器中转换视频。');
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) {
    throw UnsupportedError('当前版本暂不支持在浏览器中保存 GIF。');
  }
}
