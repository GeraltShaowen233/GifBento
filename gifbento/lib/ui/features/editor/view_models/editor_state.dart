import '../../../../domain/models/gif_artifact.dart';
import '../../../../domain/models/gif_export_options.dart';
import '../../../../domain/models/gif_size_estimate.dart';
import '../../../../domain/models/video_source.dart';

enum EditorStatus { idle, selecting, ready, exporting, completed, saving }

class EditorState {
  const EditorState({
    this.status = EditorStatus.idle,
    this.source,
    this.options = const GifExportOptions(),
    this.estimate,
    this.artifact,
    this.exportProgress = 0,
    this.message,
    this.scrubPosition,
  });

  final EditorStatus status;
  final VideoSource? source;
  final GifExportOptions options;
  final GifSizeEstimate? estimate;
  final GifArtifact? artifact;
  final double exportProgress;
  final String? message;
  final Duration? scrubPosition;

  bool get isBusy =>
      status == EditorStatus.selecting ||
      status == EditorStatus.exporting ||
      status == EditorStatus.saving;

  EditorState copyWith({
    EditorStatus? status,
    VideoSource? source,
    GifExportOptions? options,
    GifSizeEstimate? estimate,
    GifArtifact? artifact,
    bool clearArtifact = false,
    double? exportProgress,
    String? message,
    bool clearMessage = false,
    Duration? scrubPosition,
    bool clearScrubPosition = false,
  }) {
    return EditorState(
      status: status ?? this.status,
      source: source ?? this.source,
      options: options ?? this.options,
      estimate: estimate ?? this.estimate,
      artifact: clearArtifact ? null : artifact ?? this.artifact,
      exportProgress: exportProgress ?? this.exportProgress,
      message: clearMessage ? null : message ?? this.message,
      scrubPosition: clearScrubPosition ? null : scrubPosition ?? this.scrubPosition,
    );
  }
}
