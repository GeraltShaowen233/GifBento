import 'package:flutter/material.dart';

import '../../../core/widgets/video_preview.dart';
import '../../access/view_models/access_view_model.dart';
import '../../access/views/pro_sheet.dart';
import '../view_models/editor_state.dart';
import '../view_models/editor_view_model.dart';
import 'export_settings_card.dart';
import 'video_details_card.dart';
import 'video_picker_card.dart';

class EditorScreen extends StatelessWidget {
  const EditorScreen({super.key, required this.viewModel, required this.accessViewModel});

  final EditorViewModel viewModel;
  final AccessViewModel accessViewModel;
  static const _wideLayoutBreakpoint = 900.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.gif_box_rounded),
            SizedBox(width: 10),
            Text('GifBento'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final state = viewModel.state;
          return LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      constraints.maxWidth < 600 ? 14 : 24,
                      16,
                      constraints.maxWidth < 600 ? 14 : 24,
                      24,
                    ),
                    child: state.source == null
                        ? _EmptyEditor(viewModel: viewModel, state: state)
                        : _LoadedEditor(
                            viewModel: viewModel,
                            accessViewModel: accessViewModel,
                            state: state,
                            isWide: constraints.maxWidth >= _wideLayoutBreakpoint,
                          ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EmptyEditor extends StatelessWidget {
  const _EmptyEditor({required this.viewModel, required this.state});

  final EditorViewModel viewModel;
  final EditorState state;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 36),
          Text(
            '把视频变成恰到好处的 GIF',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '选择帧率与输出尺寸，在保存之前清楚了解文件大小。',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 30),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: VideoPickerCard(
              onPick: viewModel.selectVideo,
              isLoading: state.status == EditorStatus.selecting,
              isSupported: viewModel.isSupported,
            ),
          ),
          if (state.message != null) ...[
            const SizedBox(height: 14),
            _MessageBanner(message: state.message!, onDismiss: viewModel.dismissMessage),
          ],
          const SizedBox(height: 24),
          const _FeatureSummary(),
        ],
      ),
    );
  }
}

class _LoadedEditor extends StatelessWidget {
  const _LoadedEditor({
    required this.viewModel,
    required this.accessViewModel,
    required this.state,
    required this.isWide,
  });

  final EditorViewModel viewModel;
  final AccessViewModel accessViewModel;
  final EditorState state;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final source = state.source!;
    final estimate = state.estimate!;
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VideoDetailsCard(source: source, onChangeVideo: viewModel.selectVideo),
        const SizedBox(height: 14),
        Card(
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: source.aspectRatio,
            child: VideoPreview(
              source: source,
              onDisplaySizeResolved: viewModel.setDisplaySize,
              crop: state.options.crop,
              onCropChanged: viewModel.setCrop,
              scrubPosition: state.scrubPosition,
              trimStart: state.options.trimStart,
              trimEnd: state.options.effectiveTrimEnd(source.duration),
            ),
          ),
        ),
        if (state.message != null) ...[
          const SizedBox(height: 14),
          _MessageBanner(message: state.message!, onDismiss: viewModel.dismissMessage),
        ],
      ],
    );
    final settings = ExportSettingsCard(
      source: source,
      options: state.options,
      estimate: estimate,
      status: state.status,
      progress: state.exportProgress,
      artifact: state.artifact,
      onFramesPerSecondChanged: viewModel.setFramesPerSecond,
      onScaleDivisorChanged: viewModel.setScaleDivisor,
      onCustomSizeChanged: viewModel.setCustomSize,
      onOptimizationChanged: viewModel.setOptimization,
      onTrimRangeChanged: viewModel.setTrimRange,
      onTrimRangeChangeEnd: viewModel.finishScrubbing,
      onResetCrop: viewModel.resetCrop,
      scrubPosition: state.scrubPosition,
      onExport: viewModel.exportGif,
      onCancel: viewModel.cancelExport,
      onSave: () => _save(context),
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SingleChildScrollView(child: preview)),
          const SizedBox(width: 18),
          SizedBox(width: 390, child: SingleChildScrollView(child: settings)),
        ],
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [preview, const SizedBox(height: 14), settings],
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

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.tertiaryContainer,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: colors.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: colors.onTertiaryContainer)),
            ),
            IconButton(
              tooltip: '关闭',
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureSummary extends StatelessWidget {
  const _FeatureSummary();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: const [
        _FeaturePill(icon: Icons.speed_rounded, text: '可调帧率'),
        _FeaturePill(icon: Icons.aspect_ratio_rounded, text: '多种尺寸'),
        _FeaturePill(icon: Icons.calculate_outlined, text: '大小预估'),
        _FeaturePill(icon: Icons.lock_outline_rounded, text: '本地处理'),
      ],
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(avatar: Icon(icon, size: 18), label: Text(text));
  }
}
