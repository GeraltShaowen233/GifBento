import 'package:flutter/material.dart';

import 'domain/repositories/gif_repository.dart';
import 'ui/features/editor/view_models/editor_view_model.dart';
import 'ui/features/editor/views/editor_screen.dart';

class GifBentoApp extends StatefulWidget {
  const GifBentoApp({super.key, required this.repository});

  final GifRepository repository;

  @override
  State<GifBentoApp> createState() => _GifBentoAppState();
}

class _GifBentoAppState extends State<GifBentoApp> {
  late final EditorViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = EditorViewModel(widget.repository);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7657E8),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'GifBento',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.surfaceContainerLowest,
          foregroundColor: colorScheme.onSurface,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      home: EditorScreen(viewModel: _viewModel),
    );
  }
}
