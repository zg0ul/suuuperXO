part of '../stats_screen.dart';

class _MatchRow extends StatelessWidget {
  final MatchSummary match;

  const _MatchRow({required this.match});

  String _opponent(AppLocalizations l10n) => switch (match.bot) {
    null => match.online ? l10n.onlineFriend : l10n.sameDevice,
    BotDifficulty.easy => l10n.botEasy,
    BotDifficulty.medium => l10n.botMedium,
    BotDifficulty.hard => l10n.botHard,
    BotDifficulty.impossible => l10n.botImpossible,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, resultColor) = switch (match.outcome) {
      MatchOutcome.win => (l10n.resultWin, AppTheme.teal),
      MatchOutcome.loss => (l10n.resultLoss, AppTheme.pink),
      MatchOutcome.draw => (l10n.resultDraw, AppTheme.muted),
    };
    final date = DateFormat.MMMd(Localizations.localeOf(context).toString()).format(match.completedAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppSpacing.s18)),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(color: resultColor, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: AppSpacing.s10),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _opponent(l10n),
                    style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w600, color: Colors.white),
                  ),
                  Text(
                    l10n.matchDetails(match.moveCount, date),
                    style: AppTypography.style(AppTypography.labelSmall, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              label,
              style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w700, color: resultColor),
            ),
          ],
        ),
      ),
    );
  }
}
