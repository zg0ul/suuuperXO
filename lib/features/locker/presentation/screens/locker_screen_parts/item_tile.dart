part of '../locker_screen.dart';

/// One item: its picture in full colour, its name and, while locked, what it takes to get it. Everything stays on one
/// line, so the tiles of a row are always the same height.
class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.item, required this.status, required this.shown, required this.onTap});

  final CosmeticDefinition item;
  final LockerStatus status;

  /// Whether the preview is showing this item.
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final equipped = status == LockerStatus.equipped;
    final name = item.name(l10n);
    var state = status.label(l10n).toLowerCase();
    if (status == LockerStatus.locked) {
      state = l10n.lockerLockedSemantics(state, item.unlockText(l10n, sold: ref.watch(storeAvailableProvider)));
      final progress = item.progressText(l10n, ref.watch(unlockProgressProvider(item.id)));
      if (progress != null) state = l10n.lockerLockedSemantics(state, progress);
    }

    return StickerCard(
      color: shown ? AppTheme.cardRaised : AppTheme.card,
      borderColor: equipped
          ? AppTheme.yellow
          : shown
          ? Colors.white
          : AppTheme.ink,
      radius: AppSpacing.s20,
      depth: AppSticker.shadowSm,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s8),
      selected: shown,
      semanticLabel: l10n.lockerItemSemantics(name, item.kind(l10n), state),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: LockerItemArt(item: item)),
              const SizedBox(height: AppSpacing.s6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
              if (status == LockerStatus.locked) ...[const SizedBox(height: AppSpacing.s6), _UnlockChip(item: item)],
            ],
          ),
          if (equipped)
            const PositionedDirectional(
              top: -AppSpacing.s2,
              end: AppSpacing.none,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, color: AppTheme.ink, size: AppSpacing.s20),
              ),
            ),
        ],
      ),
    );
  }
}
