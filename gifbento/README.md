# GifBento

GifBento turns a local video into a looping GIF without uploading the source file.

## Features

- Pick and preview a local video.
- Inspect its duration, resolution, frame rate, and file size.
- Select an output frame rate and export at the crop size, 1/2, 1/4, 1/8, or exact custom dimensions.
- See an estimated output-size range before conversion.
- Trim the GIF with a two-ended time range and live scrub preview.
- Move and resize a visual crop frame over the video.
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
