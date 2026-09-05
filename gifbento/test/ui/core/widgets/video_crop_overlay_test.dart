import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/domain/models/video_crop.dart';
import 'package:gifbento/ui/core/widgets/video_crop_overlay.dart';

void main() {
  testWidgets('moves the crop rectangle within the video bounds', (tester) async {
    final crop = ValueNotifier<VideoCrop>(
      const VideoCrop(left: 0.1, top: 0.1, width: 0.6, height: 0.6),
    );
    addTearDown(crop.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: ValueListenableBuilder<VideoCrop>(
              valueListenable: crop,
              builder: (context, value, _) {
                return VideoCropOverlay(crop: value, onChanged: (value) => crop.value = value);
              },
            ),
          ),
        ),
      ),
    );

    await tester.dragFrom(
      tester.getCenter(find.byKey(const Key('cropMoveArea'))),
      const Offset(30, 20),
    );
    await tester.pump();

    expect(crop.value.left, closeTo(0.2, 0.02));
    expect(crop.value.top, closeTo(0.2, 0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('resizes the crop rectangle from a corner handle', (tester) async {
    final crop = ValueNotifier<VideoCrop>(
      const VideoCrop(left: 0.1, top: 0.1, width: 0.6, height: 0.6),
    );
    addTearDown(crop.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: ValueListenableBuilder<VideoCrop>(
              valueListenable: crop,
              builder: (context, value, _) {
                return VideoCropOverlay(crop: value, onChanged: (value) => crop.value = value);
              },
            ),
          ),
        ),
      ),
    );

    final handle = find.byKey(const Key('cropBottomRightHandle'));
    expect(tester.getSize(handle), const Size.square(96));
    await tester.dragFrom(tester.getCenter(handle), const Offset(30, 20));
    await tester.pump();

    expect(crop.value.width, closeTo(0.7, 0.02));
    expect(crop.value.height, closeTo(0.7, 0.02));
    expect(tester.takeException(), isNull);
  });

  testWidgets('grabs a crop corner from outside its visible border', (tester) async {
    final crop = ValueNotifier<VideoCrop>(
      const VideoCrop(left: 0.2, top: 0.2, width: 0.6, height: 0.6),
    );
    addTearDown(crop.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: ValueListenableBuilder<VideoCrop>(
              valueListenable: crop,
              builder: (context, value, _) {
                return VideoCropOverlay(crop: value, onChanged: (value) => crop.value = value);
              },
            ),
          ),
        ),
      ),
    );

    final surface = find.byKey(const Key('cropGestureSurface'));
    final origin = tester.getTopLeft(surface);
    final gesture = await tester.startGesture(origin + const Offset(40, 20));
    await gesture.moveBy(const Offset(-20, -10));
    await gesture.up();
    await tester.pump();

    expect(crop.value.left, closeTo(0.133, 0.02));
    expect(crop.value.top, closeTo(0.15, 0.02));
  });

  testWidgets('shows the crop guide without intercepting or changing it', (tester) async {
    const initialCrop = VideoCrop(left: 0.1, top: 0.2, width: 0.7, height: 0.6);
    var crop = initialCrop;

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: VideoCropOverlay(
              crop: crop,
              interactive: false,
              onChanged: (value) => crop = value,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('cropGuideOverlay')), findsOneWidget);
    expect(find.byKey(const Key('cropTopLeftHandle')), findsOneWidget);
    expect(find.byKey(const Key('cropGestureSurface')), findsNothing);
    expect(crop, initialCrop);
  });

  testWidgets('places full-frame handles inside a padded video viewport', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: VideoCropOverlay(
              crop: const VideoCrop.full(),
              viewport: const Rect.fromLTWH(24, 24, 252, 152),
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );

    final surfaceOrigin = tester.getTopLeft(find.byKey(const Key('cropGestureSurface')));
    final topLeft = tester.getCenter(find.byKey(const Key('cropTopLeftHandle')));
    final bottomRight = tester.getCenter(find.byKey(const Key('cropBottomRightHandle')));
    expect(topLeft - surfaceOrigin, const Offset(24, 24));
    expect(bottomRight - surfaceOrigin, const Offset(276, 176));
  });
}
