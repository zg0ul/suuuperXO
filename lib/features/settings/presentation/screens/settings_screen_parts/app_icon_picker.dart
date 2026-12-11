part of '../settings_screen.dart';

class _AppIconPicker extends ConsumerWidget {
  final AppIcon selected;

  const _AppIconPicker({required this.selected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    Future<void> select(AppIcon icon) async {
      final changed = await ref.read(appIconProvider.notifier).select(icon);
      if (changed || !context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.appIconChangeFailed)));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final icon in AppIcon.values)
                _AppIconTile(
                  icon: icon,
                  label: switch (icon) {
                    AppIcon.zoom => l10n.appIconZoom,
                    AppIcon.pop => l10n.appIconPop,
                    AppIcon.board => l10n.appIconBoard,
                  },
                  selected: icon == selected,
                  onTap: () => unawaited(select(icon)),
                ),
            ],
          ),
          // Android closes an app whose launcher entry changes, so IconChangeActivity.kt reopens it.
          if (Theme.of(context).platform == TargetPlatform.android) ...[
            const SizedBox(height: AppSpacing.s12),
            Text(
              l10n.appIconRestartHint,
              textAlign: TextAlign.center,
              style: AppTypography.style(AppTypography.bodySmall, color: AppTheme.muted),
            ),
          ],
        ],
      ),
    );
  }
}
