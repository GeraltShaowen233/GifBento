import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../../domain/models/gif_artifact.dart';
import '../models/video_file_selection.dart';
import 'file_service.dart';

FileService createFileService() => NativeFileService();

class NativeFileService implements FileService {
  @override
  Future<VideoFileSelection?> pickVideo() async {
    final file = await FilePicker.pickFile(
      dialogTitle: '选择要转换的视频',
      type: FileType.video,
      compressionQuality: 0,
    );
    if (file == null) return null;

    return VideoFileSelection(
      uri: file.uri,
      name: file.name,
      byteLength: await file.length(),
    );
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) async {
    final bytes = await File(artifact.path).readAsBytes();
    return FilePicker.saveFile(
      dialogTitle: '保存 GIF',
      fileName: artifact.suggestedName,
      bytes: bytes,
      mimeType: 'image/gif',
    );
  }
}
