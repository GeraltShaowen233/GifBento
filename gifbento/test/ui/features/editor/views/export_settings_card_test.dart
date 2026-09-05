import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_export_options.dart';
import 'package:gifbento/domain/models/gif_size_estimate.dart';
import 'package:gifbento/domain/models/video_crop.dart';
import 'package:gifbento/domain/models/video_source.dart';
import 'package:gifbento/ui/features/editor/view_models/editor_state.dart';
import 'package:gifbento/ui/features/editor/views/export_settings_card.dart';

void main() {
  testWidgets('applies an exact custom resolution', (tester) async {
    int? appliedWidth;
    int? appliedHeight;
    Duration? trimStart;
    Duration? trimEnd;
    var trimFinished = false;
    var cropReset = false;
    GifOptimization? optimization;
    final source = VideoSource(
      uri: Uri.file('/portrait.mp4'),
      name: 'portrait.mp4',
      duration: const Duration(seconds: 5),
      width: 1080,
      height: 1920,
      framesPerSecond: 30,
      byteLength: 1024,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExportSettingsCard(
              source: source,
              options: const GifExportOptions(
                customWidth: 540,
                customHeight: 960,
                trimStart: Duration(seconds: 1),
                trimEnd: Duration(seconds: 4),
                crop: VideoCrop(left: 0.1, top: 0.1, width: 0.8, height: 0.8),
              ),
              estimate: const GifSizeEstimate(lowerBytes: 1024, upperBytes: 2048),
              status: EditorStatus.ready,
              progress: 0,
              artifact: null,
              onFramesPerSecondChanged: (_) {},
              onScaleDivisorChanged: (_) {},
              onCustomSizeChanged: (width, height) {
                appliedWidth = width;
                appliedHeight = height;
              },
              onOptimizationChanged: (value) => optimization = value,
              onTrimRangeChanged: (start, end) {
                trimStart = start;
                trimEnd = end;
              },
              onTrimRangeChangeEnd: () => trimFinished = true,
              onResetCrop: () => cropReset = true,
              scrubPosition: const Duration(seconds: 2),
              onExport: () {},
              onCancel: () {},
              onSave: () {},
            ),
          ),
        ),
      ),
    );

    final slider = tester.widget<RangeSlider>(find.byKey(const Key('trimRangeSlider')));
    expect(find.byKey(const Key('scrubPreview')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('scrubPreview'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('trimRangeSlider'))).dy),
    );
    slider.onChanged!(const RangeValues(1500, 3500));
    slider.onChangeEnd!(const RangeValues(1500, 3500));
    expect(trimStart, const Duration(milliseconds: 1500));
    expect(trimEnd, const Duration(milliseconds: 3500));
    expect(trimFinished, isTrue);

    await tester.ensureVisible(find.byKey(const Key('resetCropButton')));
    await tester.tap(find.byKey(const Key('resetCropButton')));
    expect(cropReset, isTrue);

    await tester.tap(find.byKey(const Key('resolutionSelector')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1/2 分辨率'), findsOneWidget);
    expect(find.textContaining('1/8 分辨率'), findsOneWidget);
    await tester.tap(find.text('自定义输出尺寸').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('customWidthField')), findsOneWidget);
    expect(find.byKey(const Key('customHeightField')), findsOneWidget);

    final optimizationSelector = tester.widget<SegmentedButton<GifOptimization>>(
      find.byKey(const Key('optimizationSelector')),
    );
    optimizationSelector.onSelectionChanged!({GifOptimization.compact});
    expect(optimization, GifOptimization.compact);
    expect(find.textContaining('适合大多数表情包'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('customWidthField')), '600');
    await tester.enterText(find.byKey(const Key('customHeightField')), '1000');
    await tester.ensureVisible(find.byKey(const Key('applyCustomResolutionButton')));
    await tester.tap(find.byKey(const Key('applyCustomResolutionButton')));

    expect(appliedWidth, 600);
    expect(appliedHeight, 1000);
  });
}
