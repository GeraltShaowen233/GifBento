import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/gif_cutout_source.dart';
import 'package:gifbento/ui/features/gif_cutout/view_models/gif_cutout_view_model.dart';
import 'package:gifbento/ui/features/gif_cutout/views/gif_cutout_screen.dart';
import 'package:gifbento/ui/features/access/view_models/access_view_model.dart';

import '../../../../fakes/fake_access_repository.dart';
import '../../../../fakes/fake_gif_cutout_repository.dart';

void main() {
  testWidgets('offers full export and save after a successful mask', (tester) async {
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final repository = FakeGifCutoutRepository()
      ..sourceToPick = GifCutoutSource(
        name: 'character.gif',
        byteLength: 1024,
        width: 1,
        height: 1,
        totalFrameCount: 2,
        frames: [
          GifCutoutFrame(pngBytes: png, duration: const Duration(milliseconds: 100)),
          GifCutoutFrame(pngBytes: png, duration: const Duration(milliseconds: 100)),
        ],
        originalBytes: png,
      );
    final viewModel = GifCutoutViewModel(repository);
    final accessViewModel = AccessViewModel(FakeAccessRepository());
    await accessViewModel.initialize();
    addTearDown(viewModel.dispose);
    addTearDown(accessViewModel.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: GifCutoutScreen(
          viewModel: viewModel,
          accessViewModel: accessViewModel,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('pickCutoutGifButton')));
    await tester.pumpAndSettle();
    await viewModel.addPoint(0.5, 0.5);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cutoutFrameTimeline')), findsOneWidget);
    expect(find.byKey(const Key('cutoutPreviewModeSelector')), findsOneWidget);
    expect(find.byKey(const Key('undoCutoutPointButton')), findsOneWidget);
    expect(find.text('本地推理结果'), findsNothing);

    final generateButton = find.byKey(const Key('generateCutoutDraftButton'));
    await tester.scrollUntilVisible(
      generateButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(generateButton);
    await tester.pumpAndSettle();

    final exportButton = find.byKey(const Key('exportCutoutGifButton'));
    await tester.tap(exportButton);
    await tester.pumpAndSettle();

    expect(repository.exportWasCalled, isTrue);
    expect(find.byKey(const Key('saveCutoutGifButton')), findsOneWidget);
  });
}
