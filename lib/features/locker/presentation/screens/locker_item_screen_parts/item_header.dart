part of '../locker_item_screen.dart';

class _ItemHeader extends StatelessWidget {
  const _ItemHeader({required this.item, required this.status});

  final CosmeticDefinition item;
  final LockerStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StickerCard(
            color: AppTheme.cardRaised,
            radius: AppSticker.radiusSm,
            depth: AppSticker.shadowSm,
            padding: EdgeInsets.zero,
            width: AppSpacing.s48,
            height: AppSpacing.s48,
            semanticLabel: l10n.lockerBack,
            onTap: () => context.canPop() ? context.pop() : context.go('/locker'),
            child: const Center(
              child: Icon(Icons.chevron_left_rounded, color: Colors.white, size: AppSpacing.s32),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name(l10n),
                  style: AppTypography.style(AppTypography.headlineLarge, weight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.s4),
                LockerStatusTags(item: item, status: status, alignment: WrapAlignment.start),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
