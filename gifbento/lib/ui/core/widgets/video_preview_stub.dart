import 'package:flutter/material.dart';

import '../../../domain/models/video_source.dart';

class VideoPreview extends StatelessWidget {
  const VideoPreview({super.key, required this.source});

  final VideoSource source;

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
