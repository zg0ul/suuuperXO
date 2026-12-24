part of '../locker_screen.dart';

/// The preview's board. A placement effect lands a mark on it, and a celebration goes off over it.
class _StageBoard extends StatelessWidget {
  const _StageBoard({required this.item, required this.plays});

  final CosmeticDefinition item;
  final int plays;

  @override
  Widget build(BuildContext context) {
    final celebrates = item.category == CosmeticCategory.victoryCelebration;
    return Stack(
      children: [
        // The marks say nothing useful out loud: the item's name and status are beside them.
        ExcludeSemantics(
          child: item.category == CosmeticCategory.placementAnimation
              ? _LandingBoard(key: ValueKey((item.id, plays)))
              : MiniBoard(board: stageBoard),
        ),
        if (celebrates)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.s20),
              child: KeyedSubtree(
                key: ValueKey((item.id, plays)),
                child: VictoryCelebration(celebrationId: item.id),
              ),
            ),
          ),
        // On the right in Arabic too: the board never mirrors, and this is its empty corner.
        Positioned(
          top: AppSpacing.none,
          right: AppSpacing.none,
          child: IconButton(
            tooltip: context.l10n.lockerSeeMore(item.name(context.l10n)),
            onPressed: () => unawaited(
              context.pushNamed<void>(LockerItemRoute.name, pathParameters: {LockerItemRoute.itemId: item.id}),
            ),
            icon: const DecoratedBox(
              decoration: BoxDecoration(color: AppTheme.ink, shape: BoxShape.circle),
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.s6),
                child: Icon(Icons.open_in_full_rounded, color: Colors.white, size: AppSpacing.s18),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
