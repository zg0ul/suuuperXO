part of '../stats_screen.dart';

class _MatchRow extends StatelessWidget {
  final MatchSummary match;
  final Color xColor;
  final Color oColor;

  const _MatchRow({required this.match, required this.xColor, required this.oColor});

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
      MatchOutcome.win => (l10n.winAbbreviation, xColor),
      MatchOutcome.loss => (l10n.lossAbbreviation, oColor),
      MatchOutcome.draw => (l10n.drawAbbreviation, AppTheme.textSecondary),
    };
    final date = DateFormat.MMMd(Localizations.localeOf(context).toString()).format(match.completedAt);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _opponent(l10n),
                  style: GoogleFonts.spaceGrotesk(
                    fontWeight: FontWeight.w600,
                    fontSize: AppTypography.bodySmall,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  l10n.matchDetails(match.moveCount, date),
                  style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.labelSmall, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s4),
            decoration: BoxDecoration(
              color: resultColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: GoogleFonts.jetBrainsMono(
                fontWeight: FontWeight.w700,
                fontSize: AppTypography.body,
                color: resultColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
