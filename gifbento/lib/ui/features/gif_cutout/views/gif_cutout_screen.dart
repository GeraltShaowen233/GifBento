import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../domain/models/gif_cutout_point.dart';
import '../../../../domain/models/gif_cutout_source.dart';
import '../../../core/formatters.dart';
import '../../access/view_models/access_view_model.dart';
import '../../access/views/pro_sheet.dart';
import '../view_models/gif_cutout_state.dart';
import '../view_models/gif_cutout_view_model.dart';

class GifCutoutScreen extends StatelessWidget {
  const GifCutoutScreen({super.key, required this.viewModel, required this.accessViewModel});

  final GifCutoutViewModel viewModel;
  final AccessViewModel accessViewModel;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) viewModel.stopPreviewPlayback();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('GIF 抠图'),
              SizedBox(width: 9),
              _TestingBadge(),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final state = viewModel.state;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _ValidationBanner(),
                      const SizedBox(height: 14),
                      if (state.source == null)
                        _GifPickerCard(
                          isLoading: state.status == GifCutoutStatus.decoding,
                          isSupported: viewModel.isSupported,
                          modelName: viewModel.modelName,
                          onPick: viewModel.pickGif,
                        )
                      else
                        _CutoutWorkspace(
                          state: state,
                          onPickAgain: viewModel.pickGif,
                          onSelectFrame: viewModel.selectFrame,
                          onModeChanged: viewModel.setForegroundMode,
                          onPointAdded: viewModel.addPoint,
                          onClear: viewModel.clearPoints,
                          onUndo: viewModel.undoLastPoint,
                          onPreviewModeChanged: viewModel.setPreviewMode,
                          onTogglePlayback: viewModel.togglePreviewPlayback,
                          onGenerate: viewModel.generateAllFrames,
                          onExport: viewModel.exportGif,
                          onCancelExport: viewModel.cancelExport,
                          onSave: () => _save(context),
                        ),
                      if (state.message != null) ...[
                        const SizedBox(height: 12),
                        _Message(message: state.message!),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    if (!await accessViewModel.canSaveNow()) {
      if (!context.mounted) return;
      await showProSheet(context, accessViewModel);
      return;
    }
    final saved = await viewModel.saveGif();
    if (saved) await accessViewModel.recordSuccessfulSave();
  }
}

class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, color: colors.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '这是测试中的本地功能。先自动处理，再逐帧检查；你可以在任何一帧添加保留点或排除点。较长 GIF 会需要更多时间和内存。',
              style: TextStyle(color: colors.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _TestingBadge extends StatelessWidget {
  const _TestingBadge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '测试中',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.onTertiaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _GifPickerCard extends StatelessWidget {
  const _GifPickerCard({
    required this.isLoading,
    required this.isSupported,
    required this.modelName,
    required this.onPick,
  });

  final bool isLoading;
  final bool isSupported;
  final String modelName;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.gif_box_outlined, size: 58),
            const SizedBox(height: 12),
            Text('选择一个 GIF', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text('$modelName · 离线模型约 29.1 MB'),
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const Key('pickCutoutGifButton'),
              onPressed: isLoading || !isSupported ? null : onPick,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.folder_open_rounded),
              label: Text(isLoading ? '正在解码…' : '选择 GIF'),
            ),
            if (!isSupported) ...[
              const SizedBox(height: 12),
              const Text('技术验证目前仅支持 Android。'),
            ],
          ],
        ),
      ),
    );
  }
}

class _CutoutWorkspace extends StatelessWidget {
  const _CutoutWorkspace({
    required this.state,
    required this.onPickAgain,
    required this.onSelectFrame,
    required this.onModeChanged,
    required this.onPointAdded,
    required this.onClear,
    required this.onUndo,
    required this.onPreviewModeChanged,
    required this.onTogglePlayback,
    required this.onGenerate,
    required this.onExport,
    required this.onCancelExport,
    required this.onSave,
  });

  final GifCutoutState state;
  final VoidCallback onPickAgain;
  final ValueChanged<int> onSelectFrame;
  final ValueChanged<bool> onModeChanged;
  final Future<void> Function(double x, double y) onPointAdded;
  final VoidCallback onClear;
  final VoidCallback onUndo;
  final ValueChanged<GifCutoutPreviewMode> onPreviewModeChanged;
  final VoidCallback onTogglePlayback;
  final VoidCallback onGenerate;
  final VoidCallback onExport;
  final VoidCallback onCancelExport;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final source = state.source!;
    final frame = source.frames[state.selectedFrameIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(source.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(
                        '${source.width} × ${source.height} · ${source.totalFrameCount} 帧 · ${formatBytes(source.byteLength)}',
                      ),
                    ],
                  ),
                ),
                TextButton(onPressed: state.isBusy ? null : onPickAgain, child: const Text('更换')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '第 ${state.selectedFrameIndex + 1} / ${source.frames.length} 帧',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (source.frames.length > 1)
                  Slider(
                    key: const Key('cutoutFrameSlider'),
                    min: 0,
                    max: (source.frames.length - 1).toDouble(),
                    divisions: source.frames.length - 1,
                    value: state.selectedFrameIndex.toDouble(),
                    label: '${state.selectedFrameIndex + 1}',
                    onChanged: state.isBusy ? null : (value) => onSelectFrame(value.round()),
                  ),
                if (source.frames.length > 1) ...[
                  const SizedBox(height: 4),
                  _FrameTimeline(
                    source: source,
                    selectedIndex: state.selectedFrameIndex,
                    processedFrames: state.frameResults.keys.toSet(),
                    enabled: !state.isBusy,
                    onSelected: onSelectFrame,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton.filledTonal(
                      key: const Key('cutoutPreviewPlaybackButton'),
                      onPressed: state.isBusy || source.frames.length < 2 ? null : onTogglePlayback,
                      icon: Icon(state.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      tooltip: state.isPlaying ? '暂停预览' : '播放预览',
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SegmentedButton<GifCutoutPreviewMode>(
                        key: const Key('cutoutPreviewModeSelector'),
                        segments: const [
                          ButtonSegment(
                            value: GifCutoutPreviewMode.original,
                            label: Text('原图'),
                          ),
                          ButtonSegment(
                            value: GifCutoutPreviewMode.mask,
                            label: Text('蒙版'),
                          ),
                          ButtonSegment(
                            value: GifCutoutPreviewMode.cutout,
                            label: Text('效果'),
                          ),
                        ],
                        selected: {state.previewMode},
                        onSelectionChanged: (selection) => onPreviewModeChanged(selection.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  key: const Key('cutoutPointModeSelector'),
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.add_circle_outline_rounded),
                      label: Text('保留点'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.remove_circle_outline_rounded),
                      label: Text('排除点'),
                    ),
                  ],
                  selected: {state.isForegroundMode},
                  onSelectionChanged: state.isBusy
                      ? null
                      : (selection) => onModeChanged(selection.first),
                ),
                const SizedBox(height: 10),
                Text(
                  state.isForegroundMode ? '点击想保留的角色，可添加多个绿色点。' : '点击被误选的背景，用红色点排除。',
                ),
                const SizedBox(height: 12),
                _CutoutCanvas(
                  frameBytes: frame.pngBytes,
                  sourceWidth: source.width,
                  sourceHeight: source.height,
                  maskBytes: state.result?.maskPngBytes,
                  cutoutBytes: state.result?.cutoutPngBytes,
                  previewMode: state.previewMode,
                  points: state.points,
                  enabled: !state.isBusy,
                  onPointAdded: onPointAdded,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        state.status == GifCutoutStatus.segmenting ? '本地模型正在计算蒙版…' : '点击画面即可重新计算。',
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('undoCutoutPointButton'),
                      onPressed: state.points.isEmpty || state.isBusy ? null : onUndo,
                      icon: const Icon(Icons.undo_rounded),
                      label: const Text('撤销'),
                    ),
                    TextButton.icon(
                      key: const Key('clearCutoutPointsButton'),
                      onPressed: state.points.isEmpty || state.isBusy ? null : onClear,
                      icon: const Icon(Icons.clear_all_rounded),
                      label: const Text('清除'),
                    ),
                  ],
                ),
                if (state.status == GifCutoutStatus.segmenting) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        if (state.frameResults.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ExportCard(
            state: state,
            onGenerate: onGenerate,
            onExport: onExport,
            onCancel: onCancelExport,
            onSave: onSave,
          ),
        ],
      ],
    );
  }
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({
    required this.state,
    required this.onGenerate,
    required this.onExport,
    required this.onCancel,
    required this.onSave,
  });

  final GifCutoutState state;
  final VoidCallback onGenerate;
  final VoidCallback onExport;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final source = state.source!;
    final result = state.result ?? state.frameResults.values.first;
    final referenceFrameIndex = state.frameResults.containsKey(state.selectedFrameIndex)
        ? state.selectedFrameIndex
        : state.frameResults.keys.first;
    final estimatedSeconds =
        (source.totalFrameCount * result.inferenceDuration.inMilliseconds / 1000).ceil();
    final isGenerating = state.status == GifCutoutStatus.generating;
    final isExporting = state.status == GifCutoutStatus.exporting;
    final isSaving = state.status == GifCutoutStatus.saving;
    final artifact = state.artifact;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '处理整个 GIF',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              state.hasDraft
                  ? '全部帧草稿已经保存在本机。现在可以播放检查，或逐帧添加红绿点修正。'
                  : '先以第 ${referenceFrameIndex + 1} 帧为参考，自动生成全部 ${source.totalFrameCount} 帧的抠图草稿。预计约 $estimatedSeconds 秒。',
            ),
            const SizedBox(height: 12),
            if (isGenerating || isExporting) ...[
              LinearProgressIndicator(value: state.exportProgress),
              const SizedBox(height: 8),
              Text(
                '${isGenerating ? '正在生成全部帧' : '正在编码 GIF'} '
                '${(state.exportProgress * 100).round()}%',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('cancelCutoutExportButton'),
                onPressed: onCancel,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(isGenerating ? '取消生成' : '取消导出'),
              ),
            ] else if (!state.hasDraft) ...[
              FilledButton.icon(
                key: const Key('generateCutoutDraftButton'),
                onPressed: state.isBusy ? null : onGenerate,
                icon: const Icon(Icons.auto_awesome_motion_rounded),
                label: const Text('生成全部帧'),
              ),
              const SizedBox(height: 8),
              const Text('每帧都会自动生成提示点和蒙版；完成后只需修改有问题的帧。'),
            ] else if (artifact == null) ...[
              FilledButton.icon(
                key: const Key('exportCutoutGifButton'),
                onPressed: state.isBusy ? null : onExport,
                icon: const Icon(Icons.gif_box_rounded),
                label: const Text('导出透明 GIF'),
              ),
              const SizedBox(height: 8),
              const Text('导出只编码当前草稿，不会重新运行全部帧的模型。'),
            ] else ...[
              _Metric(label: '输出大小', value: formatBytes(artifact.byteLength)),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('saveCutoutGifButton'),
                onPressed: isSaving ? null : onSave,
                icon: isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_alt_rounded),
                label: Text(isSaving ? '正在保存…' : '保存透明 GIF'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: state.isBusy ? null : onExport,
                child: const Text('重新导出'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FrameTimeline extends StatelessWidget {
  const _FrameTimeline({
    required this.source,
    required this.selectedIndex,
    required this.processedFrames,
    required this.enabled,
    required this.onSelected,
  });

  final GifCutoutSource source;
  final int selectedIndex;
  final Set<int> processedFrames;
  final bool enabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 78,
      child: ListView.separated(
        key: const Key('cutoutFrameTimeline'),
        scrollDirection: Axis.horizontal,
        itemCount: source.frames.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final selected = index == selectedIndex;
          final processed = processedFrames.contains(index);
          return GestureDetector(
            key: Key('cutoutFrameThumbnail$index'),
            onTap: enabled ? () => onSelected(index) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 62,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.memory(source.frames[index].pngBytes, fit: BoxFit.cover),
                  ),
                  Positioned(
                    left: 3,
                    bottom: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ),
                  if (processed)
                    const Positioned(
                      right: 3,
                      top: 3,
                      child: Icon(Icons.check_circle_rounded, color: Color(0xFF35C66A), size: 16),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CutoutCanvas extends StatelessWidget {
  const _CutoutCanvas({
    required this.frameBytes,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.maskBytes,
    required this.cutoutBytes,
    required this.previewMode,
    required this.points,
    required this.enabled,
    required this.onPointAdded,
  });

  final Uint8List frameBytes;
  final int sourceWidth;
  final int sourceHeight;
  final Uint8List? maskBytes;
  final Uint8List? cutoutBytes;
  final GifCutoutPreviewMode previewMode;
  final List<GifCutoutPoint> points;
  final bool enabled;
  final Future<void> Function(double x, double y) onPointAdded;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: sourceWidth / sourceHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: GestureDetector(
          key: const Key('cutoutCanvas'),
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled
              ? (details) {
                  final box = context.findRenderObject()! as RenderBox;
                  final x = (details.localPosition.dx / box.size.width).clamp(0.0, 1.0);
                  final y = (details.localPosition.dy / box.size.height).clamp(0.0, 1.0);
                  onPointAdded(x, y);
                }
              : null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (previewMode == GifCutoutPreviewMode.cutout)
                CustomPaint(painter: const _TransparencyPainter())
              else
                const ColoredBox(color: Color(0xFF17151E)),
              if (previewMode != GifCutoutPreviewMode.cutout || cutoutBytes == null)
                Image.memory(frameBytes, fit: BoxFit.fill, gaplessPlayback: true),
              if (previewMode == GifCutoutPreviewMode.mask && maskBytes != null)
                Opacity(
                  opacity: 0.58,
                  child: Image.memory(maskBytes!, fit: BoxFit.fill, gaplessPlayback: true),
                ),
              if (previewMode == GifCutoutPreviewMode.cutout && cutoutBytes != null)
                Image.memory(cutoutBytes!, fit: BoxFit.fill, gaplessPlayback: true),
              CustomPaint(painter: _PointPainter(points: points)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransparencyPainter extends CustomPainter {
  const _TransparencyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tile = 18.0;
    final light = Paint()..color = const Color(0xFFE8E8E8);
    final dark = Paint()..color = const Color(0xFFC9C9C9);
    for (var y = 0.0; y < size.height; y += tile) {
      for (var x = 0.0; x < size.width; x += tile) {
        final even = ((x / tile).floor() + (y / tile).floor()).isEven;
        canvas.drawRect(Rect.fromLTWH(x, y, tile, tile), even ? light : dark);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TransparencyPainter oldDelegate) => false;
}

class _PointPainter extends CustomPainter {
  const _PointPainter({required this.points});

  final List<GifCutoutPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    for (final point in points) {
      final center = Offset(point.x * size.width, point.y * size.height);
      canvas.drawCircle(center, 9, Paint()..color = Colors.white);
      canvas.drawCircle(
        center,
        6,
        Paint()..color = point.isForeground ? const Color(0xFF35C66A) : const Color(0xFFE34D59),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PointPainter oldDelegate) => oldDelegate.points != points;
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: colors.onErrorContainer)),
    );
  }
}
