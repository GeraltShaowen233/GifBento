import 'package:flutter/foundation.dart';

import '../../../../data/services/media_processing_service.dart';
import '../../../../domain/models/gif_export_options.dart';
import '../../../../domain/models/video_crop.dart';
import '../../../../domain/models/video_source.dart';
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
  _TrimHandle? _activeTrimHandle;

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
      final options = _state.options.copyWith(
        trimStart: Duration.zero,
        useFullDuration: true,
        crop: const VideoCrop.full(),
      );
      _activeTrimHandle = null;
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

  void setScaleDivisor(int value) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final options = _state.options.copyWith(scaleDivisor: value, clearCustomSize: true);
    _applyOptions(source, options);
  }

  void setCustomSize(int width, int height) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final options = _state.options.copyWith(customWidth: width, customHeight: height);
    _applyOptions(source, options);
  }

  void setOptimization(GifOptimization value) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    _applyOptions(source, _state.options.copyWith(optimization: value));
  }

  void setTrimRange(Duration start, Duration end) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final safeStart = start < Duration.zero ? Duration.zero : start;
    final safeEnd = end > source.duration ? source.duration : end;
    if (safeEnd - safeStart < const Duration(milliseconds: 100)) return;

    final previousEnd = _state.options.effectiveTrimEnd(source.duration);
    final startDelta = (safeStart - _state.options.trimStart).abs();
    final endDelta = (safeEnd - previousEnd).abs();
    var activeHandle = _activeTrimHandle;
    if (activeHandle == null) {
      if (startDelta == Duration.zero && endDelta == Duration.zero) return;
      activeHandle = startDelta >= endDelta ? _TrimHandle.start : _TrimHandle.end;
      _activeTrimHandle = activeHandle;
    }
    final previewPosition = switch (activeHandle) {
      _TrimHandle.start => safeStart,
      _TrimHandle.end => safeEnd,
    };
    final options = _state.options.copyWith(trimStart: safeStart, trimEnd: safeEnd);
    _setState(
      _state.copyWith(
        status: EditorStatus.ready,
        options: options,
        estimate: _estimateGifSize(source, options),
        scrubPosition: previewPosition,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
  }

  void finishScrubbing() {
    _activeTrimHandle = null;
    if (_state.scrubPosition == null) return;
    _setState(_state.copyWith(clearScrubPosition: true));
  }

  void setCrop(VideoCrop crop) {
    final source = _state.source;
    if (source == null || _state.isBusy || crop == _state.options.crop) return;
    _applyOptions(source, _state.options.copyWith(crop: crop));
  }

  void resetCrop() => setCrop(const VideoCrop.full());

  void setDisplaySize(int width, int height) {
    final source = _state.source;
    if (source == null || width <= 0 || height <= 0) return;
    if (source.width == width && source.height == height) return;
    final correctedSource = source.copyWith(width: width, height: height);
    _setState(
      _state.copyWith(
        source: correctedSource,
        estimate: _estimateGifSize(correctedSource, _state.options),
        clearArtifact: true,
      ),
    );
  }

  void _applyOptions(VideoSource source, GifExportOptions options) {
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

  Future<bool> saveGif() async {
    final artifact = _state.artifact;
    if (artifact == null || _state.isBusy) return false;
    _setState(_state.copyWith(status: EditorStatus.saving, clearMessage: true));
    try {
      final uri = await _repository.saveGif(artifact);
      _setState(
        _state.copyWith(
          status: EditorStatus.completed,
          message: uri == null ? '已取消保存，生成的 GIF 仍可再次保存。' : 'GIF 已保存。',
        ),
      );
      return uri != null;
    } catch (error) {
      _setState(
        _state.copyWith(status: EditorStatus.completed, message: _messageFor(error)),
      );
      return false;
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

enum _TrimHandle { start, end }
