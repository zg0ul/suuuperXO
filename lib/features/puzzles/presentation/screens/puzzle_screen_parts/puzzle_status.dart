part of '../puzzle_screen.dart';

/// What is happening now: your move and how many are left, the check, the answer, a miss or the win.
class _PuzzleStatus extends ConsumerWidget {
  const _PuzzleStatus({required this.view, required this.isToday});

  final PuzzleView view;

  /// Only today's win promises a new puzzle tomorrow.
  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final solved = view.phase == PuzzlePhase.solved;
    final streak = puzzleStreak(ref.watch(puzzleProgressProvider), ref.read(puzzleClockProvider)());
    final (title, body) = switch (view.phase) {
      PuzzlePhase.loading => (l10n.puzzleLoading, null),
      PuzzlePhase.unavailable => (l10n.puzzleUnavailable, null),
      PuzzlePhase.yourMove => (l10n.puzzleYourMove, l10n.puzzleMovesLeft(view.movesLeft)),
      PuzzlePhase.checking => (l10n.puzzleChecking, null),
      PuzzlePhase.replying => (l10n.puzzleReplying, null),
      PuzzlePhase.missed => (l10n.puzzleMissed, null),
      PuzzlePhase.solved => (
        l10n.puzzleSolved,
        view.hintUsed
            ? l10n.puzzleSolvedWithHint
            : isToday
            ? '${l10n.puzzleSolvedBody} ${l10n.puzzleStreak(streak)}'
            : l10n.puzzleStreak(streak),
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: StickerCard(
        color: solved ? AppTheme.yellow : AppTheme.card,
        radius: AppSticker.radiusSm,
        depth: AppSticker.shadowSm,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
        child: Semantics(
          liveRegion: true,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.s2,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.style(
                    AppTypography.title,
                    weight: FontWeight.w700,
                    color: solved ? AppTheme.ink : AppTheme.textPrimary,
                  ),
                ),
                if (body != null)
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: AppTypography.style(
                      AppTypography.bodySmall,
                      weight: FontWeight.w600,
                      color: solved ? AppTheme.ink : AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
