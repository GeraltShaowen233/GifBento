class VideoSource {
  const VideoSource({
    required this.uri,
    required this.name,
    required this.duration,
    required this.width,
    required this.height,
    required this.framesPerSecond,
    required this.byteLength,
  });

  final Uri uri;
  final String name;
  final Duration duration;
  final int width;
  final int height;
  final double framesPerSecond;
  final int byteLength;

  double get aspectRatio => width / height;

  String get processingInput => uri.scheme == 'file' ? uri.toFilePath() : uri.toString();

  VideoSource copyWith({int? width, int? height}) {
    return VideoSource(
      uri: uri,
      name: name,
      duration: duration,
      width: width ?? this.width,
      height: height ?? this.height,
      framesPerSecond: framesPerSecond,
      byteLength: byteLength,
    );
  }
}
