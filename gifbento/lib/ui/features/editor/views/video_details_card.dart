import 'package:flutter/material.dart';

import '../../../../domain/models/video_source.dart';
import '../../../core/formatters.dart';

class VideoDetailsCard extends StatelessWidget {
  const VideoDetailsCard({super.key, required this.source, required this.onChangeVideo});

  final VideoSource source;
  final VoidCallback onChangeVideo;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    source.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const Key('changeVideoButton'),
                  onPressed: onChangeVideo,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('更换'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetadataChip(icon: Icons.schedule_rounded, text: formatDuration(source.duration)),
                _MetadataChip(
                  icon: Icons.aspect_ratio_rounded,
                  text: '${source.width} × ${source.height}',
                ),
                if (source.framesPerSecond > 0)
                  _MetadataChip(
                    icon: Icons.movie_filter_outlined,
                    text: '${source.framesPerSecond.toStringAsFixed(1)} fps',
                  ),
                _MetadataChip(
                  icon: Icons.storage_rounded,
                  text: formatBytes(source.byteLength),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
