class VideoFileSelection {
  const VideoFileSelection({required this.uri, required this.name, required this.byteLength});

  final Uri uri;
  final String name;
  final int byteLength;

  String get processingInput => uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
}
