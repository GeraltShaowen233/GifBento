import 'dart:io';

import 'package:flutter/services.dart';

import '../../domain/models/cutout_segmentation_result.dart';
import '../../domain/models/gif_cutout_point.dart';
import '../../domain/models/gif_cutout_source.dart';
import 'interactive_segmentation_service.dart';

InteractiveSegmentationService createInteractiveSegmentationService() =>
    NativeInteractiveSegmentationService();

class NativeInteractiveSegmentationService implements InteractiveSegmentationService {
  static const _channel = MethodChannel('com.example.gifbento/interactive_segmentation');

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  String get modelName => 'MediaPipe Magic Touch INT8';

  @override
  Future<CutoutSegmentationResult> segment({
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  }) async {
    if (!isSupported) throw UnsupportedError('技术验证目前仅接入 Android。');
    if (points.isEmpty) throw StateError('请先在目标上点一下。');
    final response = await _channel.invokeMapMethod<Object?, Object?>('segment', {
      'image': frame.pngBytes,
      'strokes': points
          .map(
            (point) => <String, Object>{
              'x': point.x,
              'y': point.y,
              'foreground': point.isForeground,
            },
          )
          .toList(growable: false),
    });
    if (response == null) throw StateError('本地模型没有返回结果。');
    final mask = response['mask'];
    final cutout = response['cutout'];
    if (mask is! Uint8List) throw StateError('本地模型返回了无效蒙版。');
    if (cutout is! Uint8List) throw StateError('本地模型返回了无效抠图画面。');
    return CutoutSegmentationResult(
      maskPngBytes: mask,
      cutoutPngBytes: cutout,
      inferenceDuration: Duration(milliseconds: (response['inferenceMs'] as num).round()),
      modelByteLength: (response['modelBytes'] as num).round(),
      processMemoryBytes: (response['memoryBytes'] as num).round(),
      maskWidth: (response['maskWidth'] as num).round(),
      maskHeight: (response['maskHeight'] as num).round(),
      foregroundCenterX: (response['foregroundCenterX'] as num?)?.toDouble(),
      foregroundCenterY: (response['foregroundCenterY'] as num?)?.toDouble(),
    );
  }

  @override
  Future<void> dispose() => _channel.invokeMethod<void>('dispose');
}
