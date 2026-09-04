# GifBento

GifBento turns a local video into a looping GIF without uploading the source file.

## Phase one features

- Pick and preview a local video.
- Inspect its duration, resolution, frame rate, and file size.
- Select an output frame rate and long-edge resolution.
- See an estimated output-size range before conversion.
- Convert with a two-pass GIF palette, progress reporting, and cancellation.
- Save the generated GIF through the native file picker.

Conversion is available on Android 7.0+, iOS 15+, and macOS 12+ in the platforms
currently generated in this repository. The web build presents the interface but
does not run the native FFmpeg conversion pipeline.

## Development

```shell
flutter pub get
flutter analyze
flutter test
flutter run
```

Open `lib/ui/features/editor/views/editor_previews.dart` in a supported IDE to use
the Flutter Widget Previewer for the video-picker card.
