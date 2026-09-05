import 'package:flutter/material.dart';

import '../../../domain/models/video_source.dart';
import '../formatters.dart';

class VideoScrubPreview extends StatelessWidget {
  const VideoScrubPreview({super.key, required this.source, required this.position});

  final VideoSource source;
  final Duration? position;

  @override
  Widget build(BuildContext context) {
    final value = position;
    if (value == null) return const SizedBox.shrink();
    return Container(
      key: const Key('scrubPreview'),
      height: 120,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF17151E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '预览 ${formatDuration(value)}',
        style: const TextStyle(color: Colors.white70),
      ),
    );
  }
}
