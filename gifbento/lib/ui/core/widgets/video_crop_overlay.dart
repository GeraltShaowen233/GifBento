import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../domain/models/video_crop.dart';

class VideoCropOverlay extends StatefulWidget {
  const VideoCropOverlay({
    super.key,
    required this.crop,
    required this.onChanged,
    this.interactive = true,
    this.viewport,
  });

  final VideoCrop crop;
  final ValueChanged<VideoCrop> onChanged;
  final bool interactive;
  final Rect? viewport;

  @override
  State<VideoCropOverlay> createState() => _VideoCropOverlayState();
}

class _VideoCropOverlayState extends State<VideoCropOverlay> {
  static const _cornerHitRadius = 64.0;

  _CropInteraction? _interaction;
  VideoCrop? _workingCrop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final viewport = widget.viewport ?? (Offset.zero & size);
        final rect = _rectFor(widget.crop, viewport);
        final visuals = Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _CropPainter(crop: rect)),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: const IgnorePointer(
                child: SizedBox.expand(key: Key('cropMoveArea')),
              ),
            ),
            for (final corner in _CropCorner.values)
              _CropHandle(key: corner.key, cropRect: rect, corner: corner),
          ],
        );
        if (!widget.interactive) {
          return IgnorePointer(key: const Key('cropGuideOverlay'), child: visuals);
        }
        return RawGestureDetector(
          key: const Key('cropGestureSurface'),
          behavior: HitTestBehavior.opaque,
          gestures: {
            EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => _beginInteraction(event.localPosition, rect),
            onPointerMove: (event) => _updateInteraction(event.delta, viewport.size),
            onPointerUp: (_) => _endInteraction(),
            onPointerCancel: (_) => _endInteraction(),
            child: visuals,
          ),
        );
      },
    );
  }

  void _beginInteraction(Offset position, Rect cropRect) {
    _workingCrop = widget.crop;
    _interaction =
        _nearestCorner(position, cropRect) ??
        (cropRect.contains(position) ? _CropInteraction.move : _CropInteraction.consume);
  }

  _CropInteraction? _nearestCorner(Offset position, Rect rect) {
    final corners = <_CropCorner, Offset>{
      _CropCorner.topLeft: rect.topLeft,
      _CropCorner.topRight: rect.topRight,
      _CropCorner.bottomLeft: rect.bottomLeft,
      _CropCorner.bottomRight: rect.bottomRight,
    };
    _CropCorner? nearest;
    var nearestDistance = double.infinity;
    for (final entry in corners.entries) {
      final distance = (position - entry.value).distance;
      if (distance <= _cornerHitRadius && distance < nearestDistance) {
        nearest = entry.key;
        nearestDistance = distance;
      }
    }
    return nearest?.interaction;
  }

  void _updateInteraction(Offset delta, Size size) {
    final interaction = _interaction;
    final base = _workingCrop;
    if (interaction == null || base == null || interaction == _CropInteraction.consume) return;

    final minimumWidth = (48 / size.width).clamp(0.05, 0.5).toDouble();
    final minimumHeight = (48 / size.height).clamp(0.05, 0.5).toDouble();
    final next = interaction == _CropInteraction.move
        ? _move(base, delta, size)
        : _resize(base, interaction.corner!, delta, size, minimumWidth, minimumHeight);
    _workingCrop = next;
    widget.onChanged(next);
  }

  void _endInteraction() {
    _interaction = null;
    _workingCrop = null;
  }

  VideoCrop _move(VideoCrop base, Offset delta, Size size) {
    return VideoCrop(
      left: (base.left + delta.dx / size.width).clamp(0.0, 1 - base.width).toDouble(),
      top: (base.top + delta.dy / size.height).clamp(0.0, 1 - base.height).toDouble(),
      width: base.width,
      height: base.height,
    );
  }

  VideoCrop _resize(
    VideoCrop base,
    _CropCorner corner,
    Offset delta,
    Size size,
    double minimumWidth,
    double minimumHeight,
  ) {
    var left = base.left;
    var top = base.top;
    var right = base.right;
    var bottom = base.bottom;
    final dx = delta.dx / size.width;
    final dy = delta.dy / size.height;

    if (corner == _CropCorner.topLeft || corner == _CropCorner.bottomLeft) {
      left = (left + dx).clamp(0.0, right - minimumWidth).toDouble();
    } else {
      right = (right + dx).clamp(left + minimumWidth, 1.0).toDouble();
    }
    if (corner == _CropCorner.topLeft || corner == _CropCorner.topRight) {
      top = (top + dy).clamp(0.0, bottom - minimumHeight).toDouble();
    } else {
      bottom = (bottom + dy).clamp(top + minimumHeight, 1.0).toDouble();
    }

    return VideoCrop(left: left, top: top, width: right - left, height: bottom - top);
  }

  Rect _rectFor(VideoCrop crop, Rect viewport) {
    return Rect.fromLTWH(
      viewport.left + crop.left * viewport.width,
      viewport.top + crop.top * viewport.height,
      crop.width * viewport.width,
      crop.height * viewport.height,
    );
  }
}

enum _CropInteraction { move, consume, topLeft, topRight, bottomLeft, bottomRight }

extension on _CropInteraction {
  _CropCorner? get corner => switch (this) {
    _CropInteraction.topLeft => _CropCorner.topLeft,
    _CropInteraction.topRight => _CropCorner.topRight,
    _CropInteraction.bottomLeft => _CropCorner.bottomLeft,
    _CropInteraction.bottomRight => _CropCorner.bottomRight,
    _ => null,
  };
}

enum _CropCorner { topLeft, topRight, bottomLeft, bottomRight }

extension on _CropCorner {
  _CropInteraction get interaction => switch (this) {
    _CropCorner.topLeft => _CropInteraction.topLeft,
    _CropCorner.topRight => _CropInteraction.topRight,
    _CropCorner.bottomLeft => _CropInteraction.bottomLeft,
    _CropCorner.bottomRight => _CropInteraction.bottomRight,
  };

  Key get key => switch (this) {
    _CropCorner.topLeft => const Key('cropTopLeftHandle'),
    _CropCorner.topRight => const Key('cropTopRightHandle'),
    _CropCorner.bottomLeft => const Key('cropBottomLeftHandle'),
    _CropCorner.bottomRight => const Key('cropBottomRightHandle'),
  };

  String get semanticsLabel => switch (this) {
    _CropCorner.topLeft => '左上角裁剪把手',
    _CropCorner.topRight => '右上角裁剪把手',
    _CropCorner.bottomLeft => '左下角裁剪把手',
    _CropCorner.bottomRight => '右下角裁剪把手',
  };
}

class _CropHandle extends StatelessWidget {
  const _CropHandle({super.key, required this.cropRect, required this.corner});

  static const _size = 96.0;
  final Rect cropRect;
  final _CropCorner corner;

  @override
  Widget build(BuildContext context) {
    final isRight = corner == _CropCorner.topRight || corner == _CropCorner.bottomRight;
    final isBottom = corner == _CropCorner.bottomLeft || corner == _CropCorner.bottomRight;
    return Positioned(
      left: (isRight ? cropRect.right : cropRect.left) - _size / 2,
      top: (isBottom ? cropRect.bottom : cropRect.top) - _size / 2,
      width: _size,
      height: _size,
      child: IgnorePointer(
        child: Semantics(
          label: corner.semanticsLabel,
          child: CustomPaint(painter: _CornerHandlePainter(corner: corner)),
        ),
      ),
    );
  }
}

class _CornerHandlePainter extends CustomPainter {
  const _CornerHandlePainter({required this.corner});

  final _CropCorner corner;

  @override
  void paint(Canvas canvas, Size size) {
    const length = 30.0;
    final isRight = corner == _CropCorner.topRight || corner == _CropCorner.bottomRight;
    final isBottom = corner == _CropCorner.bottomLeft || corner == _CropCorner.bottomRight;
    final point = Offset(size.width / 2, size.height / 2);
    final horizontalEnd = Offset(point.dx + (isRight ? -length : length), point.dy);
    final verticalEnd = Offset(point.dx, point.dy + (isBottom ? -length : length));

    final shadow = Paint()
      ..color = Colors.black54
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.square;
    final foreground = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(point, horizontalEnd, shadow);
    canvas.drawLine(point, verticalEnd, shadow);
    canvas.drawLine(point, horizontalEnd, foreground);
    canvas.drawLine(point, verticalEnd, foreground);
  }

  @override
  bool shouldRepaint(covariant _CornerHandlePainter oldDelegate) => oldDelegate.corner != corner;
}

class _CropPainter extends CustomPainter {
  const _CropPainter({required this.crop});

  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black54);
    canvas.drawRect(crop, Paint()..blendMode = BlendMode.clear);
    canvas.restore();

    final border = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(crop, border);

    final grid = Paint()
      ..color = Colors.white54
      ..strokeWidth = 1;
    for (var index = 1; index < 3; index++) {
      final x = crop.left + crop.width * index / 3;
      final y = crop.top + crop.height * index / 3;
      canvas.drawLine(Offset(x, crop.top), Offset(x, crop.bottom), grid);
      canvas.drawLine(Offset(crop.left, y), Offset(crop.right, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) => oldDelegate.crop != crop;
}
