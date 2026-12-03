import 'dart:convert';

import 'package:gifbento/domain/models/cutout_segmentation_result.dart';
import 'package:gifbento/domain/models/gif_artifact.dart';
import 'package:gifbento/domain/models/gif_cutout_point.dart';
import 'package:gifbento/domain/models/gif_cutout_source.dart';
import 'package:gifbento/domain/repositories/gif_cutout_repository.dart';

class FakeGifCutoutRepository implements GifCutoutRepository {
  GifCutoutSource? sourceToPick;
  bool pickWasCalled = false;
  bool segmentWasCalled = false;
  bool generateWasCalled = false;
  bool exportWasCalled = false;
  bool cancelWasCalled = false;
  bool saveWasCalled = false;
  List<GifCutoutPoint> receivedPoints = const [];
  CutoutSegmentationResult result = CutoutSegmentationResult(
    maskPngBytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
    cutoutPngBytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
    inferenceDuration: const Duration(milliseconds: 85),
    modelByteLength: 30525312,
    processMemoryBytes: 100 * 1024 * 1024,
    maskWidth: 256,
    maskHeight: 256,
  );
  GifArtifact artifact = const GifArtifact(
    path: '/tmp/cutout.gif',
    suggestedName: 'cutout.gif',
    byteLength: 4096,
  );

  @override
  bool get isSupported => true;

  @override
  String get modelName => 'Test model';

  @override
  Future<GifCutoutSource?> pickGif() async {
    pickWasCalled = true;
    return sourceToPick;
  }

  @override
  Future<CutoutSegmentationResult> segment({
    required int frameIndex,
    required GifCutoutFrame frame,
    required List<GifCutoutPoint> points,
  }) async {
    segmentWasCalled = true;
    receivedPoints = points;
    return result;
  }

  @override
  Future<void> generateAllFrames({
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
    generateWasCalled = true;
    receivedPoints = framePoints[referenceFrameIndex] ?? const [];
    onProgress(0.5);
    onFrameProcessed(referenceFrameIndex, receivedPoints, result);
  }

  @override
  Future<GifArtifact> exportCutoutGif({
    required void Function(double progress) onProgress,
  }) async {
    exportWasCalled = true;
    onProgress(0.5);
    return artifact;
  }

  @override
  Future<void> cancelExport() async {
    cancelWasCalled = true;
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) async {
    saveWasCalled = true;
    return Uri.file(artifact.path);
  }

  @override
  Future<void> dispose() async {}
}
