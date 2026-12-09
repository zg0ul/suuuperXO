part of '../game_screen.dart';

/// One side of the match header: mascot (with the side's badge), name and a status line. The side to move is
/// emphasised and the other's mascot dimmed.
class _PlayerIndicator extends StatelessWidget {
  final String name;
  final String characterId;
  final CharacterState characterState;
  final Player side;
  final bool active;
  final String status;

  const _PlayerIndicator({
    required this.name,
    required this.characterId,
    required this.characterState,
    required this.side,
    required this.active,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final reverse = side == Player.playerTwo;
    final texts = Column(
      crossAxisAlignment: reverse ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
        ),
        Text(
          status,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.style(
            AppTypography.label,
            weight: FontWeight.w600,
            color: active ? AppTheme.yellow : AppTheme.muted,
          ),
        ),
      ],
    );
    // Only the mascot dims: the status line must stay readable for both sides.
    final mascot = AnimatedOpacity(
      opacity: active ? 1.0 : 0.55,
      duration: const Duration(milliseconds: 300),
      child: CharacterView(characterId: characterId, state: characterState, size: 48, side: side),
    );
    final l10n = context.l10n;
    final sideLabel = side == Player.playerOne ? l10n.sideX : l10n.sideO;

    return Semantics(
      container: true,
      label: l10n.playerIndicatorLabel(name, sideLabel, status),
      excludeSemantics: true,
      child: Row(
        spacing: AppSpacing.s8,
        children: reverse ? [Expanded(child: texts), mascot] : [mascot, Expanded(child: texts)],
      ),
    );
  }
}
