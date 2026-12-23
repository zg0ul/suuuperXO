part of '../locker_screen.dart';

/// Beside the board: the mascot, the item's name, and its status with the one thing to do about it.
class _StageInfo extends ConsumerWidget {
  const _StageInfo({required this.item, required this.status, required this.theme});

  final CosmeticDefinition item;
  final LockerStatus status;
  final BoardThemeDefinition theme;

  /// Room for a line and a button at normal text size, in Arabic too, whose lines are taller. Fixed, so trying things on never moves the items below.
  static const _slotHeight = 76.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rarity = item.rarityTag(l10n);
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final unlock = item.unlock;
    final action = lockerAction(context, ref, item, status, size: StickerSize.small, packLabel: l10n.lockerSeePack);
    final int missing = unlock is Coins ? unlock.price - ref.watch(coinBalanceProvider) : 0;
    final line = switch (status) {
      LockerStatus.equipped => l10n.lockerWearing(item.category.name),
      LockerStatus.owned => l10n.lockerBought,
      LockerStatus.locked when action == null => null,
      LockerStatus.locked when unlock is Purchase => l10n.lockerInPack,
      LockerStatus.locked => missing > 0 ? l10n.lockerMoreToGo(missing) : l10n.lockerCanAfford,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CharacterView(
          characterId: item.category == CosmeticCategory.character ? item.id : mine,
          side: Player.playerOne,
          state: item.category == CosmeticCategory.victoryCelebration ? CharacterState.victory : CharacterState.happy,
          bodyColor: theme.screenIsLight ? ref.watch(markColorsProvider).x : null,
          size: AppSpacing.s72,
        ),
        const SizedBox(height: AppSpacing.s2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            spacing: AppSpacing.s8,
            children: [
              Text(
                item.name(l10n),
                maxLines: 1,
                style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: theme.screenText),
              ),
              if (rarity != null) StatusTag(label: rarity.label, kind: rarity.kind),
            ],
          ),
        ),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(_slotHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (line != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    line,
                    maxLines: 1,
                    style: AppTypography.style(
                      AppTypography.bodySmall,
                      weight: FontWeight.w600,
                      color: theme.screenMuted,
                    ),
                  ),
                )
              else
                UnlockProgressInfo(item: item, color: theme.screenMuted),
              if (line != null) const SizedBox(height: AppSpacing.s4),
              ?action,
              if (status == LockerStatus.equipped)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    spacing: AppSpacing.s4,
                    children: [
                      Icon(Icons.check_rounded, color: theme.screenText, size: AppSpacing.s20),
                      Text(
                        l10n.equipped,
                        style: AppTypography.style(
                          AppTypography.body,
                          weight: FontWeight.w700,
                          color: theme.screenText,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
