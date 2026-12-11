part of '../room_screen.dart';

/// One seat in the lobby. An empty seat shows a question mark until the friend arrives.
class _SeatCard extends StatelessWidget {
  const _SeatCard({required this.name, required this.characterId, required this.side, required this.taken});

  final String name;
  final String characterId;
  final Player side;
  final bool taken;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = taken ? l10n.seatReady : l10n.seatEmpty;
    return Semantics(
      container: true,
      label: l10n.playerIndicatorLabel(name, side == Player.playerOne ? l10n.sideX : l10n.sideO, status),
      excludeSemantics: true,
      child: StickerCard(
        color: taken ? AppTheme.cardRaised : AppTheme.card,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
        child: Column(
          children: [
            SizedBox.square(
              dimension: AppSpacing.s80,
              child: taken
                  ? CharacterView(
                      characterId: characterId,
                      state: CharacterState.happy,
                      size: AppSpacing.s80,
                      side: side,
                      showBadge: false,
                    )
                  : const Icon(Icons.question_mark_rounded, size: AppSpacing.s48, color: AppTheme.disabledInk),
            ),
            const SizedBox(height: AppSpacing.s8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.s6,
              children: [
                SideMark(side),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ),
            Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.style(
                AppTypography.body,
                weight: FontWeight.w600,
                color: taken ? AppTheme.teal : AppTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
