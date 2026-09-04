import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_full/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_full/return_code.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/models/gif_artifact.dart';
import '../../domain/models/gif_export_options.dart';
import '../models/video_file_selection.dart';
import '../models/video_metadata.dart';
import 'media_processing_service.dart';

MediaProcessingService createMediaProcessingService() => NativeMediaProcessingService();

class NativeMediaProcessingService implements MediaProcessingService {
  FFmpegSession? _activeSession;

  @override
  bool get isSupported => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  Future<VideoMetadata> probe(VideoFileSelection selection) async {
    final session = await FFprobeKit.getMediaInformation(selection.processingInput);
    final information = session.getMediaInformation();
    if (information == null) {
      final logs = await session.getAllLogsAsString();
      throw StateError(_friendlyFfmpegError('无法读取该视频', logs));
    }

    final videoStreams = information.getStreams().where((stream) => stream.getType() == 'video');
    if (videoStreams.isEmpty) throw StateError('没有在文件中找到视频轨道。');

    final stream = videoStreams.first;
    var width = stream.getWidth() ?? 0;
    var height = stream.getHeight() ?? 0;
    if (width <= 0 || height <= 0) throw StateError('无法读取视频分辨率。');

    final rotation = _readRotation(stream.getAllProperties());
    if (rotation.abs() % 180 == 90) {
      final originalWidth = width;
      width = height;
      height = originalWidth;
    }

    final durationSeconds = double.tryParse(information.getDuration() ?? '');
    if (durationSeconds == null || durationSeconds <= 0) {
      throw StateError('无法读取视频时长。');
    }

    return VideoMetadata(
      duration: Duration(milliseconds: (durationSeconds * 1000).round()),
      width: width,
      height: height,
      framesPerSecond: _parseFrameRate(stream.getAverageFrameRate()),
    );
  }

  @override
  Future<GifArtifact> exportGif({
    required VideoFileSelection selection,
    required VideoMetadata metadata,
    required GifExportOptions options,
    required ExportProgressCallback onProgress,
  }) async {
    if (_activeSession != null) throw StateError('已有转换任务正在运行。');

    final temporaryDirectory = await getTemporaryDirectory();
    final suggestedName = _suggestedName(selection.name, metadata, options);
    final outputFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}'
      'gifbento_${DateTime.now().microsecondsSinceEpoch}.gif',
    );
    final outputSize = options.outputSize(metadata.width, metadata.height);
    final filter =
        'fps=${options.framesPerSecond},'
        'scale=${outputSize.width}:${outputSize.height}:flags=lanczos,'
        'split[source][palette_input];'
        '[palette_input]palettegen=stats_mode=diff[palette];'
        '[source][palette]paletteuse=dither=sierra2_4a:diff_mode=rectangle';
    final arguments = <String>[
      '-y',
      '-i',
      selection.processingInput,
      '-filter_complex',
      filter,
      '-loop',
      '0',
      outputFile.path,
    ];

    final completer = Completer<GifArtifact>();
    final durationMs = metadata.duration.inMilliseconds;

    _activeSession = await FFmpegKit.executeWithArgumentsAsync(
      arguments,
      (session) async {
        try {
          final returnCode = await session.getReturnCode();
          if (ReturnCode.isSuccess(returnCode) && await outputFile.exists()) {
            onProgress(1);
            completer.complete(
              GifArtifact(
                path: outputFile.path,
                suggestedName: suggestedName,
                byteLength: await outputFile.length(),
              ),
            );
          } else if (ReturnCode.isCancel(returnCode)) {
            if (await outputFile.exists()) await outputFile.delete();
            completer.completeError(const ExportCancelledException());
          } else {
            final logs = await session.getAllLogsAsString();
            if (await outputFile.exists()) await outputFile.delete();
            completer.completeError(StateError(_friendlyFfmpegError('GIF 转换失败', logs)));
          }
        } catch (error, stackTrace) {
          if (!completer.isCompleted) completer.completeError(error, stackTrace);
        } finally {
          _activeSession = null;
        }
      },
      null,
      (statistics) {
        if (durationMs <= 0) return;
        final progress = statistics.getTime() / durationMs;
        onProgress(progress.clamp(0, 0.99).toDouble());
      },
    );

    return completer.future;
  }

  @override
  Future<void> cancelExport() async {
    await _activeSession?.cancel();
  }

  static double _parseFrameRate(String? value) {
    if (value == null || value.isEmpty) return 0;
    final parts = value.split('/');
    if (parts.length == 2) {
      final numerator = double.tryParse(parts.first);
      final denominator = double.tryParse(parts.last);
      if (numerator != null && denominator != null && denominator != 0) {
        return numerator / denominator;
      }
    }
    return double.tryParse(value) ?? 0;
  }

  static int _readRotation(Map<dynamic, dynamic>? properties) {
    final sideData = properties?['side_data_list'];
    if (sideData is List<Object?>) {
      for (final item in sideData) {
        if (item is Map<Object?, Object?>) {
          final rotation = item['rotation'];
          if (rotation is num) return rotation.round();
          if (rotation is String) return double.tryParse(rotation)?.round() ?? 0;
        }
      }
    }

    final tags = properties?['tags'];
    if (tags is Map<Object?, Object?>) {
      final rotation = tags['rotate'];
      if (rotation is num) return rotation.round();
      if (rotation is String) return double.tryParse(rotation)?.round() ?? 0;
    }
    return 0;
  }

  static String _suggestedName(
    String sourceName,
    VideoMetadata metadata,
    GifExportOptions options,
  ) {
    final dot = sourceName.lastIndexOf('.');
    final rawBase = dot > 0 ? sourceName.substring(0, dot) : sourceName;
    final safeBase = rawBase.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final size = options.outputSize(metadata.width, metadata.height);
    return '${safeBase}_${options.framesPerSecond}fps_${size.width}x${size.height}.gif';
  }

  static String _friendlyFfmpegError(String title, String? logs) {
    final usefulLogs = (logs ?? '').trim();
    if (usefulLogs.isEmpty) return '$title。请确认文件格式有效后重试。';
    final lastLine = usefulLogs.split('\n').where((line) => line.trim().isNotEmpty).last;
    return '$title：$lastLine';
  }
}
