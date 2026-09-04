import 'package:flutter_test/flutter_test.dart';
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
}
