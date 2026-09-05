import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
import 'package:gifbento/domain/models/video_crop.dart';
import 'package:gifbento/domain/models/video_source.dart';
import 'package:gifbento/ui/features/editor/view_models/editor_state.dart';
import 'package:gifbento/ui/features/editor/view_models/editor_view_model.dart';

import 'fakes/fake_gif_repository.dart';

void main() {
  final source = VideoSource(
    uri: Uri.file('/sample.mp4'),
    name: 'sample.mp4',
    duration: Duration(seconds: 4),
    width: 1280,
    height: 720,
    framesPerSecond: 30,
    byteLength: 500000,
  );

  test('selects a video and recalculates estimates when settings change', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);

    await viewModel.selectVideo();
    final firstEstimate = viewModel.state.estimate!.upperBytes;
    viewModel.setFramesPerSecond(24);

    expect(viewModel.state.status, EditorStatus.ready);
    expect(viewModel.state.source, source);
    expect(viewModel.state.options.framesPerSecond, 24);
    expect(viewModel.state.estimate!.upperBytes, greaterThan(firstEstimate));
  });

  test('exports and exposes the generated artifact', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();

    await viewModel.exportGif();

    expect(viewModel.state.status, EditorStatus.completed);
    expect(viewModel.state.exportProgress, 1);
    expect(viewModel.state.artifact, repository.artifact);
  });

  test('accepts an exact custom output size', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();

    viewModel.setCustomSize(540, 960);

    expect(viewModel.state.options.usesCustomSize, isTrue);
    expect(viewModel.state.options.outputSizeFor(source), (width: 540, height: 960));
  });

  test('updates optimization and its size estimate', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();
    final balancedSize = viewModel.state.estimate!.upperBytes;

    viewModel.setOptimization(GifOptimization.compact);

    expect(viewModel.state.options.optimization, GifOptimization.compact);
    expect(viewModel.state.estimate!.upperBytes, lessThan(balancedSize));
  });

  test('uses the player display size without applying rotation a second time', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();

    viewModel.setDisplaySize(720, 1280);

    expect(viewModel.state.source!.width, 720);
    expect(viewModel.state.source!.height, 1280);
    expect(viewModel.state.source!.aspectRatio, closeTo(9 / 16, 0.001));
  });

  test('updates trim preview and crop state', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();

    viewModel.setTrimRange(const Duration(seconds: 1), const Duration(seconds: 3));
    expect(viewModel.state.options.trimStart, const Duration(seconds: 1));
    expect(viewModel.state.options.trimEnd, const Duration(seconds: 3));
    expect(viewModel.state.scrubPosition, const Duration(seconds: 1));

    viewModel.finishScrubbing();
    expect(viewModel.state.scrubPosition, isNull);

    const crop = VideoCrop(left: 0.1, top: 0.2, width: 0.6, height: 0.5);
    viewModel.setCrop(crop);
    expect(viewModel.state.options.crop, crop);
    expect(viewModel.state.options.outputSizeFor(source), (width: 768, height: 360));
  });

  test('keeps preview on the active end thumb when an unchanged value repeats', () async {
    final repository = FakeGifRepository(videoToPick: source);
    final viewModel = EditorViewModel(repository);
    await viewModel.selectVideo();

    viewModel.setTrimRange(Duration.zero, source.duration);
    expect(viewModel.state.scrubPosition, isNull);

    viewModel.setTrimRange(Duration.zero, const Duration(seconds: 3));
    expect(viewModel.state.scrubPosition, const Duration(seconds: 3));

    viewModel.setTrimRange(Duration.zero, const Duration(seconds: 3));
    expect(viewModel.state.scrubPosition, const Duration(seconds: 3));

    viewModel.finishScrubbing();
    expect(viewModel.state.scrubPosition, isNull);
  });
}
