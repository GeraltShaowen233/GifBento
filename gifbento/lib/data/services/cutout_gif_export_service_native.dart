import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';
import '../../domain/repositories/gif_cutout_repository.dart';
import '../../domain/use_cases/shift_cutout_points.dart';
import 'cutout_gif_export_service.dart';
import 'interactive_segmentation_service.dart';

CutoutGifExportService createPlatformCutoutGifExportService(
  InteractiveSegmentationService segmentationService,
) => NativeCutoutGifExportService(segmentationService);

class NativeCutoutGifExportService implements CutoutGifExportService {
  NativeCutoutGifExportService(
    this._segmentationService, [
    this._shiftCutoutPoints = const ShiftCutoutPoints(),
  ]);

  final InteractiveSegmentationService _segmentationService;
  final ShiftCutoutPoints _shiftCutoutPoints;
  FFmpegSession? _activeSession;
  _PreparedCutout? _prepared;
  bool _isBusy = false;
  bool _cancelRequested = false;

  @override
  Future<void> generateDraft({
    required GifCutoutSource source,
    required int referenceFrameIndex,
    required Map<int, List<GifCutoutPoint>> framePoints,
    required Map<int, CutoutSegmentationResult> confirmedResults,
    required void Function(double progress) onProgress,
    required void Function(
      int frameIndex,
      List<GifCutoutPoint> points,
      CutoutSegmentationResult result,
    )
    onFrameProcessed,
  }) async {
    if (_isBusy) throw StateError('已有抠图任务正在运行。');
    final seedPoints =
        framePoints[referenceFrameIndex] ??
        (framePoints.values.isEmpty ? const <GifCutoutPoint>[] : framePoints.values.first);
    if (seedPoints.isEmpty) throw StateError('请先标记要保留的角色。');
    await clear();
    _isBusy = true;
    _cancelRequested = false;

    final temporaryRoot = await getTemporaryDirectory();
    final token = DateTime.now().microsecondsSinceEpoch;
    final workDirectory = Directory(
      '${temporaryRoot.path}${Platform.pathSeparator}gifbento_cutout_$token',
    );
    await workDirectory.create(recursive: true);

    ui.Codec? codec;
    var completed = false;
    try {
      codec = await ui.instantiateImageCodec(source.originalBytes);
      final totalFrames = codec.frameCount;
      if (totalFrames <= 0) throw StateError('GIF 中没有可处理的画面。');
      final decodedFrames = <_DecodedFrame>[];

      for (var index = 0; index < totalFrames; index++) {
        _throwIfCancelled();
        final frameInfo = await codec.getNextFrame();
        final byteData = await frameInfo.image.toByteData(format: ui.ImageByteFormat.png);
        frameInfo.image.dispose();
        if (byteData == null) throw StateError('无法读取第 ${index + 1} 帧。');
        final sourcePath =
            '${workDirectory.path}${Platform.pathSeparator}'
            'source_${index.toString().padLeft(5, '0')}.png';
        await File(sourcePath).writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );
        final outputPath =
            '${workDirectory.path}${Platform.pathSeparator}'
            'frame_${index.toString().padLeft(5, '0')}.png';
        decodedFrames.add(
          _DecodedFrame(
            sourcePath: sourcePath,
            outputPath: outputPath,
            duration: frameInfo.duration,
          ),
        );
        onProgress((index + 1) / totalFrames * 0.05);
      }

      codec.dispose();
      codec = null;
      final reference = referenceFrameIndex.clamp(0, totalFrames - 1);
      var processedFrames = 0;

      Future<_ProcessedFrame> processFrame(
        int index,
        List<GifCutoutPoint> fallbackPoints,
      ) async {
        _throwIfCancelled();
        final decoded = decodedFrames[index];
        final explicitPoints = framePoints[index];
        final usedPoints = explicitPoints ?? fallbackPoints;
        final result =
            confirmedResults[index] ??
            await _segmentationService.segment(
              frame: GifCutoutFrame(
                pngBytes: await File(decoded.sourcePath).readAsBytes(),
                duration: decoded.duration,
              ),
              points: usedPoints,
            );
        _throwIfCancelled();
        await File(decoded.outputPath).writeAsBytes(result.cutoutPngBytes, flush: true);
        processedFrames++;
        onProgress(0.05 + processedFrames / totalFrames * 0.9);
        onFrameProcessed(index, usedPoints, result);
        final x = result.foregroundCenterX;
        final y = result.foregroundCenterY;
        return _ProcessedFrame(
          points: usedPoints,
          center: x == null || y == null ? null : (x: x, y: y),
          hasExplicitPoints: explicitPoints != null,
        );
      }

      final referenceResult = await processFrame(reference, seedPoints);
      var forwardPoints = referenceResult.points;
      var forwardCenter = referenceResult.center;
      for (var index = reference + 1; index < totalFrames; index++) {
        final processed = await processFrame(index, forwardPoints);
        final center = processed.center;
        if (!processed.hasExplicitPoints && center != null && forwardCenter != null) {
          forwardPoints = _shiftCutoutPoints(
            processed.points,
            deltaX: center.x - forwardCenter.x,
            deltaY: center.y - forwardCenter.y,
          );
        } else {
          forwardPoints = processed.points;
        }
        forwardCenter = center ?? forwardCenter;
      }

      var backwardPoints = referenceResult.points;
      var backwardCenter = referenceResult.center;
      for (var index = reference - 1; index >= 0; index--) {
        final processed = await processFrame(index, backwardPoints);
        final center = processed.center;
        if (!processed.hasExplicitPoints && center != null && backwardCenter != null) {
          backwardPoints = _shiftCutoutPoints(
            processed.points,
            deltaX: center.x - backwardCenter.x,
            deltaY: center.y - backwardCenter.y,
          );
        } else {
          backwardPoints = processed.points;
        }
        backwardCenter = center ?? backwardCenter;
      }

      final concat = StringBuffer();
      for (final frame in decodedFrames) {
        final durationSeconds = _safeDuration(frame.duration).inMilliseconds / 1000;
        concat
          ..writeln("file '${_concatPath(frame.outputPath)}'")
          ..writeln('duration ${durationSeconds.toStringAsFixed(3)}');
      }
      concat.writeln("file '${_concatPath(decodedFrames.last.outputPath)}'");
      final concatFile = File(
        '${workDirectory.path}${Platform.pathSeparator}frames.txt',
      );
      await concatFile.writeAsString(concat.toString(), flush: true);
      _throwIfCancelled();
      for (final frame in decodedFrames) {
        final sourceFile = File(frame.sourcePath);
        if (await sourceFile.exists()) await sourceFile.delete();
      }
      _prepared = _PreparedCutout(
        sourceName: source.name,
        workDirectory: workDirectory,
        concatPath: concatFile.path,
        frames: decodedFrames,
      );
      completed = true;
      onProgress(1);
    } finally {
      codec?.dispose();
      _activeSession = null;
      _isBusy = false;
      _cancelRequested = false;
      if (!completed && await workDirectory.exists()) {
        await workDirectory.delete(recursive: true);
      }
    }
  }

  @override
  Future<void> updateFrame(int frameIndex, Uint8List cutoutPngBytes) async {
    final prepared = _prepared;
    if (prepared == null || frameIndex < 0 || frameIndex >= prepared.frames.length) return;
    await File(prepared.frames[frameIndex].outputPath).writeAsBytes(
      cutoutPngBytes,
      flush: true,
    );
  }

  @override
  Future<GifArtifact> exportDraft({
    required void Function(double progress) onProgress,
  }) async {
    final prepared = _prepared;
    if (prepared == null) throw StateError('请先生成全部帧的抠图草稿。');
    if (_isBusy) throw StateError('已有抠图任务正在运行。');
    _isBusy = true;
    _cancelRequested = false;
    final temporaryRoot = await getTemporaryDirectory();
    final outputFile = File(
      '${temporaryRoot.path}${Platform.pathSeparator}'
      'gifbento_cutout_${DateTime.now().microsecondsSinceEpoch}.gif',
    );
    try {
      onProgress(0);
      await _encodeGif(prepared.concatPath, outputFile.path, onProgress);
      _throwIfCancelled();
      onProgress(1);
      return GifArtifact(
        path: outputFile.path,
        suggestedName: '${_safeBaseName(prepared.sourceName)}_cutout.gif',
        byteLength: await outputFile.length(),
      );
    } on CutoutExportCancelledException {
      if (await outputFile.exists()) await outputFile.delete();
      rethrow;
    } catch (_) {
      if (await outputFile.exists()) await outputFile.delete();
      rethrow;
    } finally {
      _activeSession = null;
      _isBusy = false;
      _cancelRequested = false;
    }
  }

  Future<void> _encodeGif(
    String concatPath,
    String outputPath,
    void Function(double progress) onProgress,
  ) async {
    final completer = Completer<void>();
    _activeSession = await FFmpegKit.executeWithArgumentsAsync(
      [
        '-f',
        'concat',
        '-safe',
        '0',
        '-i',
        concatPath,
        '-filter_complex',
        '[0:v]split[a][b];[a]palettegen=reserve_transparent=1:stats_mode=diff[p];'
            '[b][p]paletteuse=alpha_threshold=128:dither=sierra2_4a',
        '-fps_mode',
        'vfr',
        '-loop',
        '0',
        outputPath,
      ],
      (session) async {
        final returnCode = await session.getReturnCode();
        if (ReturnCode.isSuccess(returnCode)) {
          onProgress(0.99);
          completer.complete();
        } else if (ReturnCode.isCancel(returnCode) || _cancelRequested) {
          completer.completeError(const CutoutExportCancelledException());
        } else {
          final logs = (await session.getAllLogsAsString())?.trim();
          final detail = logs == null || logs.isEmpty
              ? '请确认 GIF 文件有效后重试。'
              : logs.split('\n').where((line) => line.trim().isNotEmpty).last;
          completer.completeError(StateError('透明 GIF 编码失败：$detail'));
        }
      },
    );
    return completer.future;
  }

  @override
  Future<void> cancel() async {
    _cancelRequested = true;
    await _activeSession?.cancel();
  }

  @override
  Future<void> clear() async {
    final prepared = _prepared;
    _prepared = null;
    if (prepared != null && await prepared.workDirectory.exists()) {
      await prepared.workDirectory.delete(recursive: true);
    }
  }

  void _throwIfCancelled() {
    if (_cancelRequested) throw const CutoutExportCancelledException();
  }

  static Duration _safeDuration(Duration duration) =>
      duration < const Duration(milliseconds: 20) ? const Duration(milliseconds: 100) : duration;

  static String _concatPath(String path) => path.replaceAll('\\', '/').replaceAll("'", "'\\''");

  static String _safeBaseName(String sourceName) {
    final dot = sourceName.lastIndexOf('.');
    final base = dot > 0 ? sourceName.substring(0, dot) : sourceName;
    return base.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  }
}

class _DecodedFrame {
  const _DecodedFrame({
    required this.sourcePath,
    required this.outputPath,
    required this.duration,
  });

  final String sourcePath;
  final String outputPath;
  final Duration duration;
}

class _ProcessedFrame {
  const _ProcessedFrame({
    required this.points,
    required this.center,
    required this.hasExplicitPoints,
  });

  final List<GifCutoutPoint> points;
  final ({double x, double y})? center;
  final bool hasExplicitPoints;
}

class _PreparedCutout {
  const _PreparedCutout({
    required this.sourceName,
    required this.workDirectory,
    required this.concatPath,
    required this.frames,
  });

  final String sourceName;
  final Directory workDirectory;
  final String concatPath;
  final List<_DecodedFrame> frames;
}
