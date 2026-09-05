import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../domain/models/video_source.dart';
import '../formatters.dart';

class VideoScrubPreview extends StatefulWidget {
  const VideoScrubPreview({super.key, required this.source, required this.position});

  final VideoSource source;
  final Duration? position;

  @override
  State<VideoScrubPreview> createState() => _VideoScrubPreviewState();
}

class _VideoScrubPreviewState extends State<VideoScrubPreview> {
  VideoPlayerController? _controller;
  Timer? _seekTimer;
  Duration? _requestedPosition;
  bool _isSeeking = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant VideoScrubPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.uri != widget.source.uri) {
      unawaited(_load());
    } else if (oldWidget.position != widget.position) {
      if (widget.position == null) {
        _seekTimer?.cancel();
        _requestedPosition = null;
      } else {
        _scheduleSeek(widget.position!);
      }
    }
  }

  Future<void> _load() async {
    _seekTimer?.cancel();
    final previous = _controller;
    _controller = null;
    await previous?.dispose();
    if (!mounted) return;

    final uri = widget.source.uri;
    final controller = uri.scheme == 'file'
        ? VideoPlayerController.file(File(uri.toFilePath()))
        : Platform.isAndroid && uri.scheme == 'content'
        ? VideoPlayerController.contentUri(uri)
        : VideoPlayerController.networkUrl(uri);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setVolume(0);
      _requestedPosition = widget.position;
      await _drainSeeks();
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _scheduleSeek(Duration position) {
    _requestedPosition = position;
    _seekTimer?.cancel();
    _seekTimer = Timer(const Duration(milliseconds: 35), () => unawaited(_drainSeeks()));
  }

  Future<void> _drainSeeks() async {
    if (_isSeeking) return;
    _isSeeking = true;
    try {
      while (_requestedPosition != null) {
        final controller = _controller;
        if (controller == null || !controller.value.isInitialized) return;
        final position = _requestedPosition!;
        _requestedPosition = null;
        await controller.seekTo(position);
      }
    } finally {
      _isSeeking = false;
    }
  }

  @override
  void dispose() {
    _seekTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = widget.position;
    if (position == null) return const SizedBox.shrink();

    final controller = _controller;
    return Container(
      key: const Key('scrubPreview'),
      height: 120,
      decoration: BoxDecoration(
        color: const Color(0xFF17151E),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_error != null)
            const Center(
              child: Text('无法加载时间预览', style: TextStyle(color: Colors.white70)),
            )
          else if (controller == null || !controller.value.isInitialized)
            const Center(child: CircularProgressIndicator())
          else
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
          Positioned(
            right: 8,
            bottom: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  formatDuration(position),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
