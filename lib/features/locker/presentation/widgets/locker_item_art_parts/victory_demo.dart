part of '../locker_item_art.dart';

/// A small card with the celebration playing behind the equipped mascot, standing for a win.
class _VictoryDemo extends StatelessWidget {
  const _VictoryDemo({required this.celebrationId, required this.size});

  final String celebrationId;
  final double size;

  static const _stage = 300.0;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.s14);
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppTheme.canvas, borderRadius: radius),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Drawn at a phone-ish size and scaled down, so the dots and bursts keep their proportions in a small tile.
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox.square(
                  dimension: _stage,
                  child: VictoryCelebration(celebrationId: celebrationId),
                ),
              ),
              Center(
                child: CharacterView(
                  characterId: CosmeticIds.characterExo,
                  state: CharacterState.victory,
                  side: Player.playerOne,
                  size: size * 0.45,
                  animate: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
