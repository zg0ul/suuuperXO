part of '../locker_screen.dart';

/// What a locked item takes, in one short pill: its price, a level, a match count that fills up, an achievement, or the
/// pack it comes in.
class _UnlockChip extends ConsumerWidget {
  const _UnlockChip({required this.item});

  final CosmeticDefinition item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final unlock = item.unlock;
    final progress = ref.watch(unlockProgressProvider(item.id));
    final inPack = unlock is Purchase && ref.watch(storeAvailableProvider);
    final (IconData? icon, Color iconColor, String label) = switch (unlock) {
      Level(:final level) => (Icons.lock_rounded, AppTheme.muted, l10n.levelLabel(level)),
      MatchesCompleted() => (null, AppTheme.muted, item.progressText(l10n, progress) ?? item.unlockText(l10n)),
      Achievement(:final id) => (Icons.emoji_events_rounded, AppTheme.yellow, achievementName(l10n, id)),
      Purchase() when inPack => (Icons.star_rounded, AppTheme.ink, l10n.lockerChipSupporter),
      _ => (Icons.lock_rounded, AppTheme.muted, l10n.lockerUnlockUnavailable),
    };
    final style = AppTypography.style(
      AppTypography.label,
      weight: FontWeight.w700,
      color: inPack ? AppTheme.ink : Colors.white,
    );
    final radius = BorderRadius.circular(AppSpacing.s12);

    return DecoratedBox(
      decoration: BoxDecoration(color: inPack ? AppTheme.yellow : AppTheme.ink, borderRadius: radius),
      child: Stack(
        children: [
          if (unlock is MatchesCompleted && progress != null && progress.current > 0)
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: progress.fraction,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppTheme.disabledFill, borderRadius: radius),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s3),
            child: SizedBox(
              height: MediaQuery.textScalerOf(context).scale(AppSpacing.s16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: DefaultTextStyle.merge(
                  style: style,
                  child: unlock is Coins
                      ? CoinAmount(amount: unlock.price, iconSize: AppSpacing.s16)
                      : Row(
                          spacing: AppSpacing.s4,
                          children: [
                            if (icon != null) Icon(icon, color: iconColor, size: AppSpacing.s16),
                            Text(label, maxLines: 1),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
