part of '../stats_screen.dart';

class _MatchRow extends StatelessWidget {
  final ({String name, bool won, int turns, String date}) match;
  final int avatarSeed;
  final Color xColor;
  final Color oColor;

  const _MatchRow({required this.match, required this.avatarSeed, required this.xColor, required this.oColor});

  @override
  Widget build(BuildContext context) {
    final isWin = match.won;
    final resultColor = isWin ? xColor : oColor;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          AvatarWidget(seed: avatarSeed, size: 34),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  match.name,
                  style: GoogleFonts.spaceGrotesk(
                    fontWeight: FontWeight.w600,
                    fontSize: AppTypography.bodySmall,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  context.l10n.matchDetails(match.turns, match.date),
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
              isWin ? context.l10n.winAbbreviation : context.l10n.lossAbbreviation,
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
