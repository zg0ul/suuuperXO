part of '../puzzles_screen.dart';

/// Today's goal with the button to play it, or a quiet note once it is done.
class _TodayCard extends ConsumerWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(puzzleTodayProvider);
    final done = ref.watch(todayPuzzleDoneProvider);
    return StickerCard(
      color: done ? AppTheme.card : AppTheme.teal,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${l10n.puzzleToday} · ${l10n.puzzleNumber(puzzleNumberOf(today))}'.toUpperCase(),
            style: AppTypography.style(
              AppTypography.label,
              weight: FontWeight.w700,
              color: done ? AppTheme.muted : AppTheme.ink,
              letterSpacing: AppTypography.labelTracking,
            ),
          ),
          Text(
            done ? l10n.puzzleSolvedCard : l10n.puzzleWinIn(winInFor(today)),
            style: AppTypography.style(
              AppTypography.headlineSmall,
              weight: FontWeight.w700,
              color: done ? Colors.white : AppTheme.ink,
            ),
          ),
          if (done)
            Text(
              l10n.puzzleNextTomorrow,
              style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.muted),
            )
          else ...[
            const SizedBox(height: AppSpacing.s12),
            StickerButton(
              label: l10n.puzzleSolveToday,
              size: StickerSize.medium,
              onPressed: () => unawaited(context.push<void>(PuzzleRoute.path)),
            ),
          ],
        ],
      ),
    );
  }
}
