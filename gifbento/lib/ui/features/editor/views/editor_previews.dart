import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'video_picker_card.dart';

@Preview(
  name: 'Video picker · phone',
  group: 'GifBento editor',
  size: Size(390, 560),
)
Widget videoPickerPhonePreview() {
  return MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7657E8)),
      useMaterial3: true,
    ),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: VideoPickerCard(onPick: _noop),
      ),
    ),
  );
}

void _noop() {}
