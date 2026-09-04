import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/app.dart';
import 'package:gifbento/ui/features/editor/views/video_picker_card.dart';

import 'fakes/fake_gif_repository.dart';

void main() {
  testWidgets('shows the empty editor and starts video selection', (tester) async {
    final repository = FakeGifRepository();
    await tester.pumpWidget(GifBentoApp(repository: repository));

    expect(find.text('GifBento'), findsOneWidget);
    expect(find.text('把视频变成恰到好处的 GIF'), findsOneWidget);
    expect(find.byKey(const Key('pickVideoButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pickVideoButton')));
    await tester.pump();

    expect(repository.pickWasCalled, isTrue);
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
