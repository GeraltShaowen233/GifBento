class VideoMetadata {
  const VideoMetadata({
    required this.duration,
    required this.width,
    required this.height,
    required this.framesPerSecond,
  });

  final Duration duration;
  final int width;
  final int height;
  final double framesPerSecond;
}
