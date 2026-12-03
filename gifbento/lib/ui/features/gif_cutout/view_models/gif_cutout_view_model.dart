import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../domain/models/cutout_segmentation_result.dart';
import '../../../../domain/models/gif_cutout_point.dart';
import '../../../../domain/repositories/gif_cutout_repository.dart';
import 'gif_cutout_state.dart';

class GifCutoutViewModel extends ChangeNotifier {
  GifCutoutViewModel(this._repository);

  final GifCutoutRepository _repository;
  var _requestId = 0;
  Timer? _previewTimer;
  GifCutoutState _state = const GifCutoutState();

  GifCutoutState get state => _state;
  bool get isSupported => _repository.isSupported;
  String get modelName => _repository.modelName;

  Future<void> pickGif() async {
    if (_state.isBusy) return;
    final requestId = ++_requestId;
    _setState(_state.copyWith(status: GifCutoutStatus.decoding, clearMessage: true));
    try {
      final source = await _repository.pickGif();
      if (requestId != _requestId) return;
      if (source == null) {
        _setState(_state.copyWith(status: GifCutoutStatus.idle));
        return;
      }
      _setState(
        GifCutoutState(
          status: GifCutoutStatus.ready,
          source: source,
          message: source.isTruncated
              ? '这个 GIF 共 ${source.totalFrameCount} 帧，编辑时间轴显示前 ${source.frames.length} 帧；导出仍会处理全部帧。'
              : null,
        ),
      );
    } catch (error) {
      if (requestId != _requestId) return;
      _setState(
        _state.copyWith(status: GifCutoutStatus.failed, message: _messageFor(error)),
      );
    }
  }

  void selectFrame(int index) {
    final source = _state.source;
    if (source == null || _state.isBusy) return;
    final safeIndex = index.clamp(0, source.frames.length - 1);
    if (safeIndex == _state.selectedFrameIndex) return;
    _requestId++;
    _stopPreview();
    _setState(
      _state.copyWith(
        status: GifCutoutStatus.ready,
        selectedFrameIndex: safeIndex,
        isPlaying: false,
        clearMessage: true,
      ),
    );
  }

  void setPreviewMode(GifCutoutPreviewMode value) {
    if (value == _state.previewMode) return;
    _setState(_state.copyWith(previewMode: value));
  }

  void togglePreviewPlayback() {
    final source = _state.source;
    if (source == null || _state.isBusy || source.frames.length < 2) return;
    if (_state.isPlaying) {
      _stopPreview();
      _setState(_state.copyWith(isPlaying: false));
      return;
    }
    _setState(_state.copyWith(isPlaying: true));
    _scheduleNextPreviewFrame();
  }

  void stopPreviewPlayback() {
    if (!_state.isPlaying) return;
    _stopPreview();
    _setState(_state.copyWith(isPlaying: false));
  }

  void setForegroundMode(bool value) {
    if (_state.isBusy || value == _state.isForegroundMode) return;
    _setState(_state.copyWith(isForegroundMode: value));
  }

  Future<void> addPoint(double x, double y) async {
    final source = _state.source;
    if (source == null || _state.isBusy || !isSupported) return;
    final point = GifCutoutPoint(
      x: x.clamp(0, 1),
      y: y.clamp(0, 1),
      isForeground: _state.isForegroundMode,
    );
    final points = List<GifCutoutPoint>.unmodifiable([..._state.points, point]);
    await _segmentCurrentFrame(points);
  }

  Future<void> undoLastPoint() async {
    if (_state.points.isEmpty || _state.isBusy) return;
    final points = _state.points.sublist(0, _state.points.length - 1);
    if (points.isEmpty) {
      clearPoints();
      return;
    }
    await _segmentCurrentFrame(List.unmodifiable(points));
  }

  Future<void> _segmentCurrentFrame(List<GifCutoutPoint> points) async {
    final source = _state.source;
    if (source == null || points.isEmpty) return;
    _stopPreview();
    final frameIndex = _state.selectedFrameIndex;
    final requestId = ++_requestId;
    final nextPoints = Map<int, List<GifCutoutPoint>>.from(_state.framePoints)
      ..[frameIndex] = points;
    final nextResults = Map<int, CutoutSegmentationResult>.from(_state.frameResults)
      ..remove(frameIndex);
    _setState(
      _state.copyWith(
        status: GifCutoutStatus.segmenting,
        framePoints: Map.unmodifiable(nextPoints),
        frameResults: Map.unmodifiable(nextResults),
        isPlaying: false,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.segment(
        frameIndex: frameIndex,
        frame: source.frames[frameIndex],
        points: points,
      );
      if (requestId != _requestId) return;
      final results = Map<int, CutoutSegmentationResult>.from(_state.frameResults)
        ..[frameIndex] = result;
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
          frameResults: Map.unmodifiable(results),
        ),
      );
    } catch (error) {
      if (requestId != _requestId) return;
      _setState(
        _state.copyWith(status: GifCutoutStatus.ready, message: _messageFor(error)),
      );
    }
  }

  void clearPoints() {
    if (_state.source == null || _state.isBusy) return;
    _requestId++;
    _stopPreview();
    final points = Map<int, List<GifCutoutPoint>>.from(_state.framePoints)
      ..remove(_state.selectedFrameIndex);
    final results = Map<int, CutoutSegmentationResult>.from(_state.frameResults)
      ..remove(_state.selectedFrameIndex);
    _setState(
      _state.copyWith(
        status: GifCutoutStatus.ready,
        framePoints: Map.unmodifiable(points),
        frameResults: Map.unmodifiable(results),
        isPlaying: false,
        hasDraft: false,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
  }

  Future<void> generateAllFrames() async {
    final source = _state.source;
    if (source == null || _state.isBusy || _state.frameResults.isEmpty) return;
    final referenceFrameIndex = _state.frameResults.containsKey(_state.selectedFrameIndex)
        ? _state.selectedFrameIndex
        : _state.frameResults.keys.first;
    _stopPreview();
    _setState(
      _state.copyWith(
        status: GifCutoutStatus.generating,
        isPlaying: false,
        exportProgress: 0,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
    try {
      await _repository.generateAllFrames(
        source: source,
        referenceFrameIndex: referenceFrameIndex,
        framePoints: _state.framePoints,
        confirmedResults: _state.frameResults,
        onProgress: (progress) {
          if (_state.status == GifCutoutStatus.generating) {
            _setState(_state.copyWith(exportProgress: progress));
          }
        },
        onFrameProcessed: (frameIndex, points, result) {
          if (_state.status != GifCutoutStatus.generating || frameIndex >= source.frames.length) {
            return;
          }
          final nextPoints = Map<int, List<GifCutoutPoint>>.from(_state.framePoints)
            ..[frameIndex] = List.unmodifiable(points);
          final nextResults = Map<int, CutoutSegmentationResult>.from(_state.frameResults)
            ..[frameIndex] = result;
          _setState(
            _state.copyWith(
              framePoints: Map.unmodifiable(nextPoints),
              frameResults: Map.unmodifiable(nextResults),
            ),
          );
        },
      );
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
          hasDraft: true,
          exportProgress: 1,
          message: '全部帧草稿已生成。可以播放检查、逐帧修正，然后导出 GIF。',
        ),
      );
    } on CutoutExportCancelledException {
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
          exportProgress: 0,
          message: '已取消生成草稿。',
        ),
      );
    } catch (error) {
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
          exportProgress: 0,
          message: _messageFor(error),
        ),
      );
    }
  }

  Future<void> exportGif() async {
    if (!_state.hasDraft || _state.isBusy) return;
    _stopPreview();
    _setState(
      _state.copyWith(
        status: GifCutoutStatus.exporting,
        isPlaying: false,
        exportProgress: 0,
        clearArtifact: true,
        clearMessage: true,
      ),
    );
    try {
      final artifact = await _repository.exportCutoutGif(
        onProgress: (progress) {
          if (_state.status == GifCutoutStatus.exporting) {
            _setState(_state.copyWith(exportProgress: progress));
          }
        },
      );
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.completed,
          artifact: artifact,
          exportProgress: 1,
          message: '透明 GIF 已生成，可以保存了。',
        ),
      );
    } on CutoutExportCancelledException {
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
          exportProgress: 0,
          message: '已取消导出，抠图草稿仍然保留。',
        ),
      );
    } catch (error) {
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.ready,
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
    _setState(_state.copyWith(status: GifCutoutStatus.saving, clearMessage: true));
    try {
      final uri = await _repository.saveGif(artifact);
      _setState(
        _state.copyWith(
          status: GifCutoutStatus.completed,
          message: uri == null ? '已取消保存，生成结果仍可再次保存。' : '透明 GIF 已保存。',
        ),
      );
      return uri != null;
    } catch (error) {
      _setState(
        _state.copyWith(status: GifCutoutStatus.completed, message: _messageFor(error)),
      );
      return false;
    }
  }

  void _setState(GifCutoutState value) {
    _state = value;
    notifyListeners();
  }

  void _scheduleNextPreviewFrame() {
    final source = _state.source;
    if (source == null || !_state.isPlaying) return;
    final duration = source.frames[_state.selectedFrameIndex].duration;
    _previewTimer = Timer(
      duration < const Duration(milliseconds: 30) ? const Duration(milliseconds: 100) : duration,
      () {
        if (!_state.isPlaying || _state.isBusy) return;
        final next = (_state.selectedFrameIndex + 1) % source.frames.length;
        _setState(_state.copyWith(selectedFrameIndex: next));
        _scheduleNextPreviewFrame();
      },
    );
  }

  void _stopPreview() {
    _previewTimer?.cancel();
    _previewTimer = null;
  }

  @override
  void dispose() {
    _requestId++;
    _stopPreview();
    unawaited(_repository.dispose());
    super.dispose();
  }

  static String _messageFor(Object error) {
    if (error is StateError) return error.message;
    if (error is UnsupportedError) return error.message?.toString() ?? '当前平台不支持。';
    return '技术验证失败：$error';
  }
}
