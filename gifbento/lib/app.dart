import 'package:flutter/material.dart';

import 'domain/repositories/gif_repository.dart';
import 'domain/repositories/gif_cutout_repository.dart';
import 'domain/repositories/access_repository.dart';
import 'ui/features/access/view_models/access_view_model.dart';
import 'ui/features/editor/view_models/editor_view_model.dart';
import 'ui/features/editor/views/editor_screen.dart';
import 'ui/features/gif_cutout/view_models/gif_cutout_view_model.dart';
import 'ui/features/gif_cutout/views/gif_cutout_screen.dart';
import 'ui/features/home/home_screen.dart';

class GifBentoApp extends StatefulWidget {
  const GifBentoApp({
    super.key,
    required this.repository,
    required this.cutoutRepository,
    required this.accessRepository,
  });

  final GifRepository repository;
  final GifCutoutRepository cutoutRepository;
  final AccessRepository accessRepository;

  @override
  State<GifBentoApp> createState() => _GifBentoAppState();
}

class _GifBentoAppState extends State<GifBentoApp> {
  late final EditorViewModel _viewModel;
  late final GifCutoutViewModel _cutoutViewModel;
  late final AccessViewModel _accessViewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = EditorViewModel(widget.repository);
    _cutoutViewModel = GifCutoutViewModel(widget.cutoutRepository);
    _accessViewModel = AccessViewModel(widget.accessRepository);
    _accessViewModel.initialize();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _cutoutViewModel.dispose();
    _accessViewModel.dispose();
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
      home: Builder(
        builder: (context) => HomeScreen(
          accessViewModel: _accessViewModel,
          onOpenVideoToGif: () => _open(
            context,
            EditorScreen(viewModel: _viewModel, accessViewModel: _accessViewModel),
          ),
          onOpenGifCutout: () => _open(
            context,
            GifCutoutScreen(
              viewModel: _cutoutViewModel,
              accessViewModel: _accessViewModel,
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}
