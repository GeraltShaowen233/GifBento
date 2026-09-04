import 'package:flutter/material.dart';

import '../../../../domain/models/gif_artifact.dart';
import '../../../../domain/models/gif_export_options.dart';
import '../../../../domain/models/gif_size_estimate.dart';
import '../../../../domain/models/video_source.dart';
import '../../../core/formatters.dart';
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
    required this.onLongEdgeChanged,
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
  final ValueChanged<int?> onLongEdgeChanged;
  final VoidCallback onExport;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  bool get _isBusy => status == EditorStatus.exporting || status == EditorStatus.saving;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outputSize = options.outputSizeFor(source);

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
              initialValue: options.longEdge ?? 0,
              decoration: const InputDecoration(
                labelText: '输出分辨率',
                prefixIcon: Icon(Icons.aspect_ratio_rounded),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('保持原始尺寸')),
                DropdownMenuItem(value: 1080, child: Text('长边 1080 px')),
                DropdownMenuItem(value: 720, child: Text('长边 720 px')),
                DropdownMenuItem(value: 480, child: Text('长边 480 px')),
                DropdownMenuItem(value: 320, child: Text('长边 320 px')),
              ],
              onChanged: _isBusy
                  ? null
                  : (value) => onLongEdgeChanged(value == null || value == 0 ? null : value),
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
