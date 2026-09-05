import 'package:flutter/material.dart';

import '../../../domain/models/video_crop.dart';
import '../../../domain/models/video_source.dart';

class VideoPreview extends StatelessWidget {
  const VideoPreview({
    super.key,
    required this.source,
    required this.onDisplaySizeResolved,
    required this.crop,
    required this.onCropChanged,
    required this.scrubPosition,
    required this.trimStart,
    required this.trimEnd,
  });

  final VideoSource source;
  final void Function(int width, int height) onDisplaySizeResolved;
  final VideoCrop crop;
  final ValueChanged<VideoCrop> onCropChanged;
  final Duration? scrubPosition;
  final Duration trimStart;
  final Duration trimEnd;

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF17151E),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '浏览器版本暂不支持本地视频预览',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ),
    );
  }
}
