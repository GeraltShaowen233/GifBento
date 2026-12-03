import 'package:flutter/material.dart';

import '../view_models/access_view_model.dart';

Future<void> showProSheet(BuildContext context, AccessViewModel viewModel) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ProSheet(viewModel: viewModel),
  );
}

class _ProSheet extends StatelessWidget {
  const _ProSheet({required this.viewModel});

  final AccessViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final status = viewModel.status;
        if (status.isPro) {
          return const SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_rounded, size: 48),
                  SizedBox(height: 12),
                  Text('永久无限版已解锁', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        }
        final price = status.localizedPrice;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.all_inclusive_rounded, size: 48),
                const SizedBox(height: 10),
                Text(
                  '永久无限版',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '一次买断，无限保存视频转 GIF 和 GIF 抠图结果。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: status.isPurchasing || !status.isStoreAvailable
                      ? null
                      : viewModel.purchaseLifetime,
                  child: Text(
                    status.isPurchasing
                        ? '正在连接商店…'
                        : price == null
                        ? '永久解锁'
                        : '$price · 永久解锁',
                  ),
                ),
                TextButton(
                  onPressed: status.isPurchasing ? null : viewModel.restorePurchases,
                  child: const Text('恢复购买'),
                ),
                if (!status.isStoreAvailable)
                  const Text(
                    '当前是开发环境，或商店商品尚未配置。实际上架价格以 App Store / Google Play 显示为准。',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                const SizedBox(height: 6),
                const Text(
                  '永久版适用于当前商店平台；同一平台使用相同商店账号可恢复购买。',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
                if (status.message != null) ...[
                  const SizedBox(height: 8),
                  Text(status.message!, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
