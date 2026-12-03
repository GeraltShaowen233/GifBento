import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../../domain/models/gif_artifact.dart';
import '../models/gif_file_selection.dart';
import 'gif_cutout_file_service.dart';

GifCutoutFileService createGifCutoutFileService() => NativeGifCutoutFileService();

class NativeGifCutoutFileService implements GifCutoutFileService {
  @override
  Future<GifFileSelection?> pickGif() async {
    final file = await FilePicker.pickFile(
      dialogTitle: '选择要验证的 GIF',
      type: FileType.custom,
      allowedExtensions: const ['gif'],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw StateError('无法读取这个 GIF。');
    return GifFileSelection(name: file.name, bytes: bytes);
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) async {
    return FilePicker.saveFile(
      dialogTitle: '保存透明 GIF',
      fileName: artifact.suggestedName,
      bytes: await File(artifact.path).readAsBytes(),
      mimeType: 'image/gif',
    );
  }
}
