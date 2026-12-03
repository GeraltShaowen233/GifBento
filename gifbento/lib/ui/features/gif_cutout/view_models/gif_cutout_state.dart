import '../../../../domain/models/cutout_segmentation_result.dart';
import '../../../../domain/models/gif_artifact.dart';
import '../../../../domain/models/gif_cutout_point.dart';
import '../../../../domain/models/gif_cutout_source.dart';

enum GifCutoutStatus {
  idle,
  decoding,
  ready,
  segmenting,
  generating,
  exporting,
  completed,
  saving,
  failed,
}

enum GifCutoutPreviewMode { original, mask, cutout }

class GifCutoutState {
  const GifCutoutState({
    this.status = GifCutoutStatus.idle,
    this.source,
    this.selectedFrameIndex = 0,
    this.framePoints = const {},
    this.frameResults = const {},
    this.isForegroundMode = true,
    this.previewMode = GifCutoutPreviewMode.mask,
    this.isPlaying = false,
    this.hasDraft = false,
    this.artifact,
    this.exportProgress = 0,
    this.message,
  });

  final GifCutoutStatus status;
  final GifCutoutSource? source;
  final int selectedFrameIndex;
  final Map<int, List<GifCutoutPoint>> framePoints;
  final Map<int, CutoutSegmentationResult> frameResults;
  final bool isForegroundMode;
  final GifCutoutPreviewMode previewMode;
  final bool isPlaying;
  final bool hasDraft;
  final GifArtifact? artifact;
  final double exportProgress;
  final String? message;

  List<GifCutoutPoint> get points => framePoints[selectedFrameIndex] ?? const [];
  CutoutSegmentationResult? get result => frameResults[selectedFrameIndex];

  bool get isBusy =>
      status == GifCutoutStatus.decoding ||
      status == GifCutoutStatus.segmenting ||
      status == GifCutoutStatus.generating ||
      status == GifCutoutStatus.exporting ||
      status == GifCutoutStatus.saving;

  GifCutoutState copyWith({
    GifCutoutStatus? status,
    GifCutoutSource? source,
    int? selectedFrameIndex,
    Map<int, List<GifCutoutPoint>>? framePoints,
    Map<int, CutoutSegmentationResult>? frameResults,
    bool? isForegroundMode,
    GifCutoutPreviewMode? previewMode,
    bool? isPlaying,
    bool? hasDraft,
    GifArtifact? artifact,
    bool clearArtifact = false,
    double? exportProgress,
    String? message,
    bool clearMessage = false,
  }) {
    return GifCutoutState(
      status: status ?? this.status,
      source: source ?? this.source,
      selectedFrameIndex: selectedFrameIndex ?? this.selectedFrameIndex,
      framePoints: framePoints ?? this.framePoints,
      frameResults: frameResults ?? this.frameResults,
      isForegroundMode: isForegroundMode ?? this.isForegroundMode,
      previewMode: previewMode ?? this.previewMode,
      isPlaying: isPlaying ?? this.isPlaying,
      hasDraft: hasDraft ?? this.hasDraft,
      artifact: clearArtifact ? null : artifact ?? this.artifact,
      exportProgress: exportProgress ?? this.exportProgress,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}
