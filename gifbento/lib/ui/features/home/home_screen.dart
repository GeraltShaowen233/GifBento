import 'package:flutter/material.dart';

import '../access/view_models/access_view_model.dart';
import '../access/views/pro_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.accessViewModel,
    required this.onOpenVideoToGif,
    required this.onOpenGifCutout,
  });

  final AccessViewModel accessViewModel;
  final VoidCallback onOpenVideoToGif;
  final VoidCallback onOpenGifCutout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.gif_box_rounded),
            SizedBox(width: 10),
            Text('GifBento'),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: accessViewModel,
        builder: (context, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '想对 GIF 做什么？',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _AccessCard(viewModel: accessViewModel),
                  const SizedBox(height: 14),
                  _FeatureCard(
                    key: const Key('videoToGifEntry'),
                    icon: Icons.movie_creation_outlined,
                    title: '视频转 GIF',
                    description: '截取时间和画面，调整帧率、分辨率与体积。',
                    onTap: onOpenVideoToGif,
                  ),
                  const SizedBox(height: 14),
                  _FeatureCard(
                    key: const Key('gifCutoutEntry'),
                    icon: Icons.auto_fix_high_rounded,
                    title: 'GIF 抠图',
                    badge: '测试中',
                    description: '纯本地生成抠图草稿，可逐帧修正并导出透明 GIF。',
                    onTap: onOpenGifCutout,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccessCard extends StatelessWidget {
  const _AccessCard({required this.viewModel});

  final AccessViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final status = viewModel.status;
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: status.isPro ? colors.primaryContainer : colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              status.isPro ? Icons.verified_rounded : Icons.savings_outlined,
              color: status.isPro ? colors.onPrimaryContainer : colors.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                status.isLoading
                    ? '正在读取使用额度…'
                    : status.isPro
                    ? '永久无限版 · 保存不限次数'
                    : '本周还可保存 ${status.remainingFreeUses}/${status.weeklyLimit} 个文件',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (!status.isPro && !status.isLoading)
              TextButton(
                onPressed: () => showProSheet(context, viewModel),
                child: const Text('升级'),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: colors.onPrimaryContainer, size: 30),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: Theme.of(
                              context,
                            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: colors.tertiaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badge!,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: colors.onTertiaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
