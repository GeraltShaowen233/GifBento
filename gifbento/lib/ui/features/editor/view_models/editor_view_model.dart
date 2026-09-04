import 'package:flutter/foundation.dart';

import '../../../../data/services/media_processing_service.dart';
import '../../../../domain/repositories/gif_repository.dart';
import '../../../../domain/use_cases/estimate_gif_size.dart';
import 'editor_state.dart';

class EditorViewModel extends ChangeNotifier {
  EditorViewModel(
    this._repository, [
    this._estimateGifSize = const EstimateGifSize(),
  ]);

  final GifRepository _repository;
  final EstimateGifSize _estimateGifSize;

  EditorState _state = const EditorState();
  EditorState get state => _state;
  bool get isSupported => _repository.isSupported;

  Future<void> selectVideo() async {
    if (_state.isBusy) return;
    _setState(_state.copyWith(status: EditorStatus.selecting, clearMessage: true));
    try {
      final source = await _repository.pickVideo();
      if (source == null) {
        _setState(
          _state.copyWith(status: _state.source == null ? EditorStatus.idle : EditorStatus.ready),
        );
        return;
      }
      final options = _state.options;
      _setState(
        EditorState(
          status: EditorStatus.ready,
          source: source,
          options: options,
          estimate: _estimateGifSize(source, options),
        ),
      );
    } catch (error) {
      _setState(
        _state.copyWith(
          status: _state.source == null ? EditorStatus.idle : EditorStatus.ready,
          message: _messageFor(error),
        ),
      );
    }
  }

  void setFramesPerSecond(int value) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final options = _state.options.copyWith(framesPerSecond: value);
    _setState(
      _state.copyWith(
        status: EditorStatus.ready,
        options: options,
        estimate: _estimateGifSize(source, options),
        clearArtifact: true,
        clearMessage: true,
      ),
    );
  }

  void setLongEdge(int? value) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final options = value == null
        ? _state.options.copyWith(keepOriginal: true)
        : _state.options.copyWith(longEdge: value);
    _setState(
      _state.copyWith(
        status: EditorStatus.ready,
        options: options,
        estimate: _estimateGifSize(source, options),
        clearArtifact: true,
        clearMessage: true,
      ),
    );
  }

  Future<void> exportGif() async {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    _setState(
      _state.copyWith(
        status: EditorStatus.exporting,
        exportProgress: 0,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
    try {
      final artifact = await _repository.exportGif(
        source: source,
        options: _state.options,
        onProgress: (progress) {
          if (_state.status == EditorStatus.exporting) {
            _setState(_state.copyWith(exportProgress: progress));
          }
        },
      );
      _setState(
        _state.copyWith(
          status: EditorStatus.completed,
          artifact: artifact,
          exportProgress: 1,
          message: '转换完成，可以保存 GIF 了。',
        ),
      );
    } on ExportCancelledException {
      _setState(
        _state.copyWith(
          status: EditorStatus.ready,
          exportProgress: 0,
          message: '已取消转换。',
        ),
      );
    } catch (error) {
      _setState(
        _state.copyWith(
          status: EditorStatus.ready,
          exportProgress: 0,
          message: _messageFor(error),
        ),
      );
    }
  }

  Future<void> cancelExport() => _repository.cancelExport();

  Future<void> saveGif() async {
    final artifact = _state.artifact;
    if (artifact == null || _state.isBusy) return;
    _setState(_state.copyWith(status: EditorStatus.saving, clearMessage: true));
    try {
      final uri = await _repository.saveGif(artifact);
      _setState(
        _state.copyWith(
          status: EditorStatus.completed,
          message: uri == null ? '已取消保存，生成的 GIF 仍可再次保存。' : 'GIF 已保存。',
        ),
      );
    } catch (error) {
      _setState(
        _state.copyWith(status: EditorStatus.completed, message: _messageFor(error)),
      );
    }
  }

  void dismissMessage() => _setState(_state.copyWith(clearMessage: true));

  void _setState(EditorState value) {
    _state = value;
    notifyListeners();
  }

  static String _messageFor(Object error) {
    if (error is StateError) return error.message;
    if (error is UnsupportedError) return error.message?.toString() ?? '当前平台暂不支持此操作。';
    return '操作失败：$error';
  }
}
