part of '../locker_item_art.dart';

/// A cell with an X that lands once with the effect when the card appears; static under reduced motion.
class _PlacementDemo extends StatelessWidget {
  const _PlacementDemo({required this.placementId, required this.size});

  final String placementId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mark = SymbolView(player: Player.playerOne, size: size * 0.5);
    final Widget landed;
    if (MediaQuery.disableAnimationsOf(context)) {
      landed = mark;
    } else {
      final fx = mark.animate();
      landed = switch (placementId) {
        CosmeticIds.placeStamp =>
          fx
              .scale(begin: const Offset(1.4, 1.4), duration: 140.ms, curve: Curves.easeIn)
              .rotate(begin: -0.03, end: 0, duration: 140.ms, curve: Curves.easeOut),
        _ => fx.scale(begin: const Offset(0.4, 0.4), duration: 220.ms, curve: Curves.easeOutBack),
      };
    }
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.cardRaised,
          borderRadius: BorderRadius.circular(AppSpacing.s14),
        ),
        child: Center(child: landed),
      ),
    );
  }
}
