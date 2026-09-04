import 'package:flutter/material.dart';

class VideoPickerCard extends StatelessWidget {
  const VideoPickerCard({
    super.key,
    required this.onPick,
    this.isLoading = false,
    this.isSupported = true,
  });

  final VoidCallback onPick;
  final bool isLoading;
  final bool isSupported;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isLoading || !isSupported ? null : onPick,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : Icon(Icons.video_file_outlined, size: 36, color: colors.onPrimaryContainer),
              ),
              const SizedBox(height: 22),
              Text(
                isSupported ? '选择一个视频' : '浏览器版本暂不支持转换',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                isSupported ? '支持常见视频格式，原始文件不会被修改' : '当前项目请在 Android、iOS 或 macOS 应用中使用',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              if (isSupported) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('pickVideoButton'),
                  onPressed: isLoading ? null : onPick,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('打开视频'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
