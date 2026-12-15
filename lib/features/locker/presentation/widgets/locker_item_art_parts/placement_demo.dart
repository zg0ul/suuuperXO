part of '../locker_item_art.dart';

/// A cell with an X that lands once with the effect when the card appears; static under reduced motion.
class _PlacementDemo extends ConsumerWidget {
  const _PlacementDemo({required this.placementId, required this.size});

  final String placementId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mark = SymbolView(player: Player.playerOne, size: size * 0.5);
    final landed = PlacementEffect(
      placementId: placementId,
      size: size * 0.58,
      color: ref.watch(markColorsProvider).x,
      child: mark,
    );
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppTheme.cardRaised, borderRadius: BorderRadius.circular(AppSpacing.s14)),
        child: Center(child: landed),
      ),
    );
  }
}
