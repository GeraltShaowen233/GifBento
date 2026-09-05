import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/gif_artifact.dart';
import '../../../../domain/models/gif_export_options.dart';
import '../../../../domain/models/gif_size_estimate.dart';
import '../../../../domain/models/video_source.dart';
import '../../../core/formatters.dart';
import '../../../core/widgets/video_scrub_preview.dart';
import '../view_models/editor_state.dart';

class ExportSettingsCard extends StatelessWidget {
  const ExportSettingsCard({
    super.key,
    required this.source,
    required this.options,
    required this.estimate,
    required this.status,
    required this.progress,
    required this.artifact,
    required this.onFramesPerSecondChanged,
    required this.onScaleDivisorChanged,
    required this.onCustomSizeChanged,
    required this.onOptimizationChanged,
    required this.onTrimRangeChanged,
    required this.onTrimRangeChangeEnd,
    required this.onResetCrop,
    required this.scrubPosition,
    required this.onExport,
    required this.onCancel,
    required this.onSave,
  });

  final VideoSource source;
  final GifExportOptions options;
  final GifSizeEstimate estimate;
  final EditorStatus status;
  final double progress;
  final GifArtifact? artifact;
  final ValueChanged<int> onFramesPerSecondChanged;
  final ValueChanged<int> onScaleDivisorChanged;
  final void Function(int width, int height) onCustomSizeChanged;
  final ValueChanged<GifOptimization> onOptimizationChanged;
  final void Function(Duration start, Duration end) onTrimRangeChanged;
  final VoidCallback onTrimRangeChangeEnd;
  final VoidCallback onResetCrop;
  final Duration? scrubPosition;
  final VoidCallback onExport;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  bool get _isBusy => status == EditorStatus.exporting || status == EditorStatus.saving;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outputSize = options.outputSizeFor(source);
    final trimEnd = options.effectiveTrimEnd(source.duration);
    final selectedDuration = options.selectedDuration(source.duration);
    final cropPixels = options.crop.pixelRectFor(source.width, source.height);
    final durationMilliseconds = source.duration.inMilliseconds.toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'GIF 设置',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text('片段范围', style: Theme.of(context).textTheme.labelLarge)),
                Text(
                  '时长 ${formatDuration(selectedDuration)}',
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium?.copyWith(color: colors.primary),
                ),
              ],
            ),
            SizedBox(
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: RangeSlider(
                      key: const Key('trimRangeSlider'),
                      min: 0,
                      max: durationMilliseconds,
                      values: RangeValues(
                        options.trimStart.inMilliseconds
                            .toDouble()
                            .clamp(0, durationMilliseconds)
                            .toDouble(),
                        trimEnd.inMilliseconds.toDouble().clamp(0, durationMilliseconds).toDouble(),
                      ),
                      labels: RangeLabels(
                        formatDuration(options.trimStart),
                        formatDuration(trimEnd),
                      ),
                      onChanged: _isBusy
                          ? null
                          : (values) => onTrimRangeChanged(
                              Duration(milliseconds: values.start.round()),
                              Duration(milliseconds: values.end.round()),
                            ),
                      onChangeEnd: _isBusy ? null : (_) => onTrimRangeChangeEnd(),
                    ),
                  ),
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 52,
                    child: VideoScrubPreview(source: source, position: scrubPosition),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('开始 ${formatDuration(options.trimStart)}'),
                Text('结束 ${formatDuration(trimEnd)}'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '拖动任一端时，预览画面会跳到对应时间点。',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text('画面裁剪', style: Theme.of(context).textTheme.labelLarge)),
                TextButton.icon(
                  key: const Key('resetCropButton'),
                  onPressed: _isBusy || options.crop.isFull ? null : onResetCrop,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('重置'),
                ),
              ],
            ),
            Text(
              '点击视频右上角的“裁剪画面”进入专用裁剪模式。',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.crop_rounded,
              label: '裁剪区域',
              value: '${cropPixels.width} × ${cropPixels.height}',
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),
            Text('帧率', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<int>(
                key: const Key('fpsSelector'),
                segments: const [
                  ButtonSegment(value: 8, label: Text('8')),
                  ButtonSegment(value: 12, label: Text('12')),
                  ButtonSegment(value: 15, label: Text('15')),
                  ButtonSegment(value: 20, label: Text('20')),
                  ButtonSegment(value: 24, label: Text('24')),
                ],
                selected: {options.framesPerSecond},
                onSelectionChanged: _isBusy
                    ? null
                    : (selection) => onFramesPerSecondChanged(selection.first),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${options.framesPerSecond} 帧/秒 · 帧率越高，动作越流畅，文件也越大',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<int>(
              key: const Key('resolutionSelector'),
              isExpanded: true,
              initialValue: options.usesCustomSize ? -1 : options.scaleDivisor,
              decoration: const InputDecoration(
                labelText: '输出分辨率',
                prefixIcon: Icon(Icons.aspect_ratio_rounded),
                border: OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: 1,
                  child: Text('裁剪框尺寸（${cropPixels.width} × ${cropPixels.height}）'),
                ),
                DropdownMenuItem(
                  value: 2,
                  child: Text(
                    '1/2 分辨率（${_scaled(cropPixels.width, 2)} × ${_scaled(cropPixels.height, 2)}）',
                  ),
                ),
                DropdownMenuItem(
                  value: 4,
                  child: Text(
                    '1/4 分辨率（${_scaled(cropPixels.width, 4)} × ${_scaled(cropPixels.height, 4)}）',
                  ),
                ),
                DropdownMenuItem(
                  value: 8,
                  child: Text(
                    '1/8 分辨率（${_scaled(cropPixels.width, 8)} × ${_scaled(cropPixels.height, 8)}）',
                  ),
                ),
                const DropdownMenuItem(value: -1, child: Text('自定义输出尺寸')),
              ],
              onChanged: _isBusy
                  ? null
                  : (value) {
                      if (value == -1) {
                        onCustomSizeChanged(outputSize.width, outputSize.height);
                      } else if (value != null) {
                        onScaleDivisorChanged(value);
                      }
                    },
            ),
            if (options.usesCustomSize) ...[
              const SizedBox(height: 12),
              _CustomResolutionFields(
                width: options.customWidth!,
                height: options.customHeight!,
                enabled: !_isBusy,
                onApply: onCustomSizeChanged,
              ),
            ],
            const SizedBox(height: 24),
            Text('体积优化', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 10),
            SegmentedButton<GifOptimization>(
              key: const Key('optimizationSelector'),
              segments: const [
                ButtonSegment(value: GifOptimization.compact, label: Text('小体积')),
                ButtonSegment(value: GifOptimization.balanced, label: Text('均衡')),
                ButtonSegment(value: GifOptimization.highQuality, label: Text('高画质')),
              ],
              selected: {options.optimization},
              onSelectionChanged: _isBusy
                  ? null
                  : (selection) => onOptimizationChanged(selection.first),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: Text(
                _optimizationDescription(options.optimization),
                key: ValueKey(options.optimization),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.photo_size_select_large_outlined,
              label: '实际输出',
              value: '${outputSize.width} × ${outputSize.height}',
            ),
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.data_usage_rounded,
              label: '预计大小',
              value: '${formatBytes(estimate.lowerBytes)} – ${formatBytes(estimate.upperBytes)}',
            ),
            const SizedBox(height: 6),
            Text(
              'GIF 压缩受画面运动和颜色影响，实际结果可能不同。',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            if (status == EditorStatus.exporting) ...[
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 10),
              Text(
                '正在转换 ${(progress * 100).round()}%',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('cancelExportButton'),
                onPressed: onCancel,
                icon: const Icon(Icons.close_rounded),
                label: const Text('取消转换'),
              ),
            ] else if (artifact != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: colors.onSecondaryContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '已生成 ${formatBytes(artifact!.byteLength)}',
                        style: TextStyle(color: colors.onSecondaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('saveGifButton'),
                onPressed: status == EditorStatus.saving ? null : onSave,
                icon: status == EditorStatus.saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_alt_rounded),
                label: Text(status == EditorStatus.saving ? '正在保存…' : '保存 GIF'),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: onExport, child: const Text('重新转换')),
            ] else
              FilledButton.icon(
                key: const Key('exportGifButton'),
                onPressed: onExport,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('转换为 GIF'),
              ),
          ],
        ),
      ),
    );
  }

  static int _scaled(int value, int divisor) => (value / divisor).round().clamp(2, 100000);

  static String _optimizationDescription(GifOptimization optimization) {
    return switch (optimization) {
      GifOptimization.compact => '减少颜色并优先压缩，文件最小；渐变处可能出现轻微色阶或网点。',
      GifOptimization.balanced => '兼顾颜色和体积，适合大多数表情包和聊天分享。',
      GifOptimization.highQuality => '保留更多颜色和细腻渐变，但文件会明显更大。',
    };
  }
}

class _CustomResolutionFields extends StatefulWidget {
  const _CustomResolutionFields({
    required this.width,
    required this.height,
    required this.enabled,
    required this.onApply,
  });

  final int width;
  final int height;
  final bool enabled;
  final void Function(int width, int height) onApply;

  @override
  State<_CustomResolutionFields> createState() => _CustomResolutionFieldsState();
}

class _CustomResolutionFieldsState extends State<_CustomResolutionFields> {
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;

  @override
  void initState() {
    super.initState();
    _widthController = TextEditingController(text: widget.width.toString());
    _heightController = TextEditingController(text: widget.height.toString());
  }

  @override
  void didUpdateWidget(covariant _CustomResolutionFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.width != widget.width) _widthController.text = widget.width.toString();
    if (oldWidget.height != widget.height) _heightController.text = widget.height.toString();
  }

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _apply() {
    final width = int.tryParse(_widthController.text);
    final height = int.tryParse(_heightController.text);
    if (width == null ||
        height == null ||
        width < 2 ||
        height < 2 ||
        width > 8192 ||
        height > 8192) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('宽度和高度请输入 2–8192 之间的整数。')),
      );
      return;
    }
    widget.onApply(width, height);
  }

  @override
  Widget build(BuildContext context) {
    final inputFormatters = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('customWidthField'),
                controller: _widthController,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                inputFormatters: inputFormatters,
                decoration: const InputDecoration(labelText: '宽度', suffixText: 'px'),
              ),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('×')),
            Expanded(
              child: TextField(
                key: const Key('customHeightField'),
                controller: _heightController,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                inputFormatters: inputFormatters,
                decoration: const InputDecoration(labelText: '高度', suffixText: 'px'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('applyCustomResolutionButton'),
          onPressed: widget.enabled ? _apply : null,
          child: const Text('应用自定义尺寸'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 9),
        Text(label),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
