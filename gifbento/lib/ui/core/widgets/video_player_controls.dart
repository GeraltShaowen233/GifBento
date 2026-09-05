import 'package:flutter/material.dart';

import '../formatters.dart';

class VideoPlayerControls extends StatelessWidget {
  const VideoPlayerControls({
    super.key,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.onPlayPause,
    required this.onSeek,
  });

  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final durationMilliseconds = duration.inMilliseconds;
    final maximum = durationMilliseconds <= 0 ? 1.0 : durationMilliseconds.toDouble();
    final current = position.inMilliseconds.clamp(0, durationMilliseconds).toDouble();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
        child: Row(
          children: [
            IconButton(
              key: const Key('videoPlayPauseButton'),
              tooltip: isPlaying ? '暂停' : '播放',
              color: Colors.white,
              onPressed: onPlayPause,
              icon: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
            ),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 5,
                  activeTrackColor: Theme.of(context).colorScheme.primary,
                  inactiveTrackColor: Colors.white30,
                  thumbColor: Colors.white,
                  overlayColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
                ),
                child: Slider(
                  key: const Key('videoPositionSlider'),
                  min: 0,
                  max: maximum,
                  value: current.clamp(0, maximum),
                  onChanged: (value) => onSeek(Duration(milliseconds: value.round())),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${formatDuration(position)} / ${formatDuration(duration)}',
              key: const Key('videoPositionLabel'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
