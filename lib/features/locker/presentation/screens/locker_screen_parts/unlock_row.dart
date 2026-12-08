part of '../locker_screen.dart';

class _UnlockRow extends StatelessWidget {
  const _UnlockRow({required this.item});

  final CosmeticDefinition item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = item.name(l10n);
    return StickerCard(
      padding: const EdgeInsets.all(AppSpacing.s12),
      semanticLabel: l10n.lockerItemSemantics(name, item.kind(l10n), l10n.lockerStatusLocked.toLowerCase()),
      onTap: () => context.pushNamed(LockerItemRoute.name, pathParameters: {LockerItemRoute.itemId: item.id}),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: AppTheme.cardRaised, borderRadius: BorderRadius.circular(AppSpacing.s14)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s8),
              child: Opacity(
                opacity: 0.6,
                child: LockerItemArt(item: item, size: AppSpacing.s40),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.s2),
                UnlockProgressInfo(item: item),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          const Icon(Icons.lock_rounded, color: AppTheme.muted, size: AppSpacing.s24),
        ],
      ),
    );
  }
}
