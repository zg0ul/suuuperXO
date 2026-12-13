part of '../coached_game_screen.dart';

/// Takes the place of the buttons once every rule has come up: the player can stop here or play on. It sits
/// under the board, so the last tip and the board stay in view.
class _DonePanel extends StatelessWidget {
  const _DonePanel({required this.rival, required this.onPlayForReal, required this.onKeepPracticing});

  final String rival;
  final VoidCallback onPlayForReal;
  final VoidCallback onKeepPracticing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s8),
      child: Semantics(
        liveRegion: true,
        child: StickerCard(
          padding: const EdgeInsets.all(AppSpacing.s14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              Text(
                l10n.coachDoneTitle,
                style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
              ),
              Text(
                l10n.coachDoneBody(rival),
                style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
              ),
              const SizedBox(height: AppSpacing.s4),
              Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: StickerButton(
                      label: l10n.coachKeepPracticing,
                      onPressed: onKeepPracticing,
                      variant: StickerVariant.secondary,
                      size: StickerSize.medium,
                    ),
                  ),
                  Expanded(
                    child: StickerButton(
                      label: l10n.coachPlayForReal,
                      onPressed: onPlayForReal,
                      size: StickerSize.medium,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
