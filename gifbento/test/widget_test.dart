import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/app.dart';
import 'package:gifbento/ui/features/editor/views/video_picker_card.dart';

import 'fakes/fake_gif_repository.dart';
import 'fakes/fake_gif_cutout_repository.dart';
import 'fakes/fake_access_repository.dart';

void main() {
  testWidgets('opens the existing video-to-GIF editor from the new home', (tester) async {
    final repository = FakeGifRepository();
    await tester.pumpWidget(
      GifBentoApp(
        repository: repository,
        cutoutRepository: FakeGifCutoutRepository(),
        accessRepository: FakeAccessRepository(),
      ),
    );

    expect(find.text('GifBento'), findsOneWidget);
    expect(find.byKey(const Key('videoToGifEntry')), findsOneWidget);
    expect(find.byKey(const Key('gifCutoutEntry')), findsOneWidget);
    expect(find.text('测试中'), findsOneWidget);

    await tester.tap(find.byKey(const Key('videoToGifEntry')));
    await tester.pumpAndSettle();
    expect(find.text('把视频变成恰到好处的 GIF'), findsOneWidget);
    expect(find.byKey(const Key('pickVideoButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pickVideoButton')));
    await tester.pump();

    expect(repository.pickWasCalled, isTrue);
  });

  testWidgets('opens the GIF cutout technical validation screen', (tester) async {
    await tester.pumpWidget(
      GifBentoApp(
        repository: FakeGifRepository(),
        cutoutRepository: FakeGifCutoutRepository(),
        accessRepository: FakeAccessRepository(),
      ),
    );

    await tester.tap(find.byKey(const Key('gifCutoutEntry')));
    await tester.pumpAndSettle();

    expect(find.text('GIF 抠图'), findsOneWidget);
    expect(find.text('测试中'), findsOneWidget);
    expect(find.byKey(const Key('pickCutoutGifButton')), findsOneWidget);
    expect(find.textContaining('逐帧检查'), findsOneWidget);
  });

  testWidgets('video picker remains usable at a narrow width', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoPickerCard(onPick: () => tapped = true),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('pickVideoButton')));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
