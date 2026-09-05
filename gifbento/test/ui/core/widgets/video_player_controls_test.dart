import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gifbento/ui/core/widgets/video_player_controls.dart';

void main() {
  testWidgets('shows prominent playback controls and seeks the video', (tester) async {
    var playPausePressed = false;
    Duration? seekPosition;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoPlayerControls(
            position: const Duration(seconds: 12),
            duration: const Duration(minutes: 1),
            isPlaying: false,
            onPlayPause: () => playPausePressed = true,
            onSeek: (position) => seekPosition = position,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('videoPlayPauseButton')), findsOneWidget);
    expect(find.byKey(const Key('videoPositionSlider')), findsOneWidget);
    expect(find.text('00:12 / 01:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('videoPlayPauseButton')));
    expect(playPausePressed, isTrue);

    final slider = tester.widget<Slider>(find.byKey(const Key('videoPositionSlider')));
    slider.onChanged!(30000);
    expect(seekPosition, const Duration(seconds: 30));
  });
}
