import 'package:gifbento/domain/models/gif_artifact.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
import 'package:gifbento/domain/models/video_source.dart';
import 'package:gifbento/domain/repositories/gif_repository.dart';

class FakeGifRepository implements GifRepository {
  FakeGifRepository({this.videoToPick});

  VideoSource? videoToPick;
  bool pickWasCalled = false;
  bool cancelWasCalled = false;
  double exportProgress = 1;
  GifArtifact artifact = const GifArtifact(
    path: '/tmp/result.gif',
    suggestedName: 'result.gif',
    byteLength: 4096,
  );

  @override
  bool get isSupported => true;

  @override
  Future<void> cancelExport() async {
    cancelWasCalled = true;
  }

  @override
  Future<GifArtifact> exportGif({
    required VideoSource source,
    required GifExportOptions options,
    required void Function(double progress) onProgress,
  }) async {
    onProgress(exportProgress);
    return artifact;
  }

  @override
  Future<VideoSource?> pickVideo() async {
    pickWasCalled = true;
    return videoToPick;
  }

  @override
  Future<Uri?> saveGif(GifArtifact artifact) async => Uri.file('/saved/result.gif');
}
