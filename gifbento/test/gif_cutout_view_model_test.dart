import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_cutout_source.dart';
import 'package:gifbento/ui/features/gif_cutout/view_models/gif_cutout_state.dart';
import 'package:gifbento/ui/features/gif_cutout/view_models/gif_cutout_view_model.dart';

import 'fakes/fake_gif_cutout_repository.dart';

void main() {
  final source = GifCutoutSource(
    name: 'sample.gif',
    byteLength: 2048,
    width: 320,
    height: 240,
    totalFrameCount: 2,
    originalBytes: Uint8List.fromList(const [71, 73, 70]),
    frames: [
      GifCutoutFrame(pngBytes: Uint8List.fromList(const [1]), duration: Duration.zero),
      GifCutoutFrame(pngBytes: Uint8List.fromList(const [2]), duration: Duration.zero),
    ],
  );

  test('loads a GIF and segments the selected frame from local points', () async {
    final repository = FakeGifCutoutRepository()..sourceToPick = source;
    final viewModel = GifCutoutViewModel(repository);

    await viewModel.pickGif();
    expect(viewModel.state.status, GifCutoutStatus.ready);
    expect(viewModel.state.source, source);

    viewModel.selectFrame(1);
    viewModel.setForegroundMode(false);
    await viewModel.addPoint(0.25, 0.75);

    expect(repository.segmentWasCalled, isTrue);
    expect(repository.receivedPoints.single.isForeground, isFalse);
    expect(repository.receivedPoints.single.x, 0.25);
    expect(viewModel.state.result, repository.result);
    expect(viewModel.state.status, GifCutoutStatus.ready);
  });

  test('clears points and the previous mask together', () async {
    final repository = FakeGifCutoutRepository()..sourceToPick = source;
    final viewModel = GifCutoutViewModel(repository);
    await viewModel.pickGif();
    await viewModel.addPoint(0.5, 0.5);

    viewModel.clearPoints();

    expect(viewModel.state.points, isEmpty);
    expect(viewModel.state.result, isNull);
  });

  test('keeps points and masks independently for each edited frame', () async {
    final repository = FakeGifCutoutRepository()..sourceToPick = source;
    final viewModel = GifCutoutViewModel(repository);
    await viewModel.pickGif();
    await viewModel.addPoint(0.2, 0.3);

    viewModel.selectFrame(1);
    expect(viewModel.state.points, isEmpty);
    expect(viewModel.state.result, isNull);
    await viewModel.addPoint(0.7, 0.8);

    viewModel.selectFrame(0);
    expect(viewModel.state.points.single.x, 0.2);
    expect(viewModel.state.result, repository.result);
    expect(viewModel.state.frameResults.keys, containsAll([0, 1]));
  });

  test('generates a reviewable draft before exporting and saving', () async {
    final repository = FakeGifCutoutRepository()..sourceToPick = source;
    final viewModel = GifCutoutViewModel(repository);
    await viewModel.pickGif();
    await viewModel.addPoint(0.5, 0.5);

    await viewModel.generateAllFrames();

    expect(repository.generateWasCalled, isTrue);
    expect(viewModel.state.hasDraft, isTrue);
    expect(viewModel.state.artifact, isNull);

    await viewModel.exportGif();

    expect(repository.exportWasCalled, isTrue);
    expect(viewModel.state.status, GifCutoutStatus.completed);
    expect(viewModel.state.artifact, repository.artifact);
    expect(viewModel.state.exportProgress, 1);

    await viewModel.saveGif();
    expect(repository.saveWasCalled, isTrue);
    expect(viewModel.state.status, GifCutoutStatus.completed);
  });
}
