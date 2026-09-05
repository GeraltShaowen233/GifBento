import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../domain/models/video_crop.dart';
import '../../../domain/models/video_source.dart';
import 'video_crop_overlay.dart';
import 'video_player_controls.dart';

class VideoPreview extends StatefulWidget {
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
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  VideoPlayerController? _controller;
  Object? _error;
  bool _isCropping = false;
  Timer? _seekTimer;
  Duration? _requestedSeek;
  bool _isSeeking = false;
  int _loadGeneration = 0;
  bool _playbackRequested = false;
  bool _isRestartingRange = false;
  Completer<void>? _seekIdleCompleter;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant VideoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.uri != widget.source.uri) {
      unawaited(_load());
    } else if (widget.scrubPosition != null && oldWidget.scrubPosition != widget.scrubPosition) {
      if (oldWidget.scrubPosition == null) unawaited(_controller?.pause());
      _scheduleSeek(widget.scrubPosition!);
    }
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    _isCropping = false;
    _playbackRequested = false;
    _seekTimer?.cancel();
    _requestedSeek = null;
    final previous = _controller;
    _controller = null;
    previous?.removeListener(_handlePlaybackProgress);
    await previous?.dispose();
    if (!mounted || generation != _loadGeneration) return;
    setState(() => _error = null);

    final uri = widget.source.uri;
    final controller = uri.scheme == 'file'
        ? VideoPlayerController.file(File(uri.toFilePath()))
        : Platform.isAndroid && uri.scheme == 'content'
        ? VideoPlayerController.contentUri(uri)
        : VideoPlayerController.networkUrl(uri);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted || generation != _loadGeneration || _controller != controller) {
        await controller.dispose();
        return;
      }
      final scrubPosition = widget.scrubPosition;
      if (scrubPosition != null) {
        _requestedSeek = scrubPosition;
        await _drainSeeks();
      }
      controller.addListener(_handlePlaybackProgress);
      if (mounted) {
        final size = controller.value.size;
        widget.onDisplaySizeResolved(size.width.round(), size.height.round());
        setState(() {});
      }
    } catch (error) {
      if (mounted && generation == _loadGeneration && _controller == controller) {
        setState(() => _error = error);
      }
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _seekTimer?.cancel();
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_handlePlaybackProgress);
    unawaited(controller?.dispose());
    if (!(_seekIdleCompleter?.isCompleted ?? true)) _seekIdleCompleter?.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return const _PreviewMessage(icon: Icons.broken_image_outlined, text: '无法预览这个视频');
    }
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(
        color: Color(0xFF17151E),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final viewport = _isCropping ? _cropViewport(size) : (Offset.zero & size);
        return ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: viewport,
                child: VideoPlayer(controller),
              ),
              if (!_isCropping)
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key('videoPreviewTapArea'),
                    behavior: HitTestBehavior.translucent,
                    onTap: _togglePlayback,
                  ),
                ),
              Positioned.fill(
                child: VideoCropOverlay(
                  crop: widget.crop,
                  onChanged: widget.onCropChanged,
                  interactive: _isCropping,
                  viewport: viewport,
                ),
              ),
              if (!_isCropping)
                Positioned(
                  top: 10,
                  right: 10,
                  child: FilledButton.tonalIcon(
                    key: const Key('enterCropModeButton'),
                    onPressed: _enterCropMode,
                    icon: const Icon(Icons.crop_rounded, size: 18),
                    label: const Text('裁剪画面'),
                  ),
                ),
              if (!_isCropping)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 8,
                  child: ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      return VideoPlayerControls(
                        position: value.position,
                        duration: value.duration,
                        isPlaying: value.isPlaying,
                        onPlayPause: _togglePlayback,
                        onSeek: _seekFromPlayerControls,
                      );
                    },
                  ),
                ),
              if (_isCropping)
                Positioned(
                  top: 4,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: const Key('resetCropOverlayButton'),
                            tooltip: '重置裁剪',
                            color: Colors.white,
                            onPressed: widget.crop.isFull
                                ? null
                                : () => widget.onCropChanged(const VideoCrop.full()),
                            icon: const Icon(Icons.restart_alt_rounded, size: 20),
                          ),
                          TextButton.icon(
                            key: const Key('finishCropModeButton'),
                            onPressed: _finishCropMode,
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('完成'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Rect _cropViewport(Size size) {
    const minimumInset = 24.0;
    if (size.width <= minimumInset * 2 || size.height <= minimumInset * 2) {
      return Offset.zero & size;
    }
    final widthScale = (size.width - minimumInset * 2) / size.width;
    final heightScale = (size.height - minimumInset * 2) / size.height;
    final scale = widthScale < heightScale ? widthScale : heightScale;
    return Alignment.center.inscribe(size * scale, Offset.zero & size);
  }

  void _enterCropMode() {
    _playbackRequested = false;
    setState(() => _isCropping = true);
    unawaited(_controller?.pause());
  }

  void _finishCropMode() {
    setState(() => _isCropping = false);
  }

  void _scheduleSeek(Duration position) {
    _playbackRequested = false;
    _requestedSeek = position;
    _seekTimer?.cancel();
    _seekTimer = Timer(const Duration(milliseconds: 35), () => unawaited(_drainSeeks()));
  }

  void _seekFromPlayerControls(Duration position) {
    _seekTimer?.cancel();
    _requestedSeek = position;
    unawaited(_drainSeeks());
  }

  Future<void> _queueSeek(Duration position) {
    _requestedSeek = position;
    _seekIdleCompleter ??= Completer<void>();
    unawaited(_drainSeeks());
    return _seekIdleCompleter!.future;
  }

  Future<void> _drainSeeks() async {
    if (_isSeeking) return;
    final initialController = _controller;
    if (initialController == null || !initialController.value.isInitialized) return;
    _isSeeking = true;
    try {
      while (_requestedSeek != null) {
        final controller = _controller;
        if (controller == null || !controller.value.isInitialized) return;
        final position = _requestedSeek!;
        _requestedSeek = null;
        try {
          await controller.seekTo(position);
        } catch (_) {
          if (_controller == controller) _requestedSeek = null;
          return;
        }
      }
    } finally {
      _isSeeking = false;
      final controller = _controller;
      if (_requestedSeek != null && controller != null && controller.value.isInitialized) {
        unawaited(_drainSeeks());
      } else {
        final completer = _seekIdleCompleter;
        _seekIdleCompleter = null;
        if (!(completer?.isCompleted ?? true)) completer?.complete();
      }
    }
  }

  void _handlePlaybackProgress() {
    final controller = _controller;
    if (controller == null || !_playbackRequested || _isRestartingRange) return;
    final value = controller.value;
    final outsideRange = value.position < widget.trimStart || value.position >= widget.trimEnd;
    if (!outsideRange && !value.isCompleted) return;
    _isRestartingRange = true;
    unawaited(_restartSelectedRange());
  }

  Future<void> _restartSelectedRange() async {
    try {
      await _queueSeek(widget.trimStart);
      final controller = _controller;
      if (_playbackRequested && controller != null) await controller.play();
    } finally {
      _isRestartingRange = false;
    }
  }

  Future<void> _togglePlayback() async {
    final controller = _controller;
    if (controller == null) return;
    _seekTimer?.cancel();
    _requestedSeek = null;
    if (controller.value.isPlaying) {
      _playbackRequested = false;
      await controller.pause();
    } else {
      _playbackRequested = true;
      final position = controller.value.position;
      if (position < widget.trimStart || position >= widget.trimEnd) {
        await _queueSeek(widget.trimStart);
      }
      if (!_playbackRequested) return;
      await controller.play();
    }
    if (mounted) setState(() {});
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF17151E),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white54, size: 42),
            const SizedBox(height: 12),
            Text(text, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
