part of '../locker_screen.dart';

/// Status line for ad removal. There is no purchase flow yet, so this never offers an action or a price.
class _RemoveAdsCard extends ConsumerWidget {
  const _RemoveAdsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final removed = ref.watch(adsRemovedProvider);
    return StickerCard(
      color: AppTheme.cardRaised,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          Icon(
            removed ? Icons.check_circle_rounded : Icons.block_rounded,
            color: removed ? AppTheme.teal : AppTheme.muted,
            size: AppSpacing.s28,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              removed ? l10n.lockerAdsRemoved : l10n.lockerRemoveAdsSoon,
              style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
