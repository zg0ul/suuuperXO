part of '../stats_screen.dart';

class _EmptyStats extends StatelessWidget {
  const _EmptyStats();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.noGamesYet,
              textAlign: TextAlign.center,
              style: GoogleFonts.spaceGrotesk(
                fontWeight: FontWeight.w700,
                fontSize: AppTypography.title,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              context.l10n.noGamesYetBody,
              textAlign: TextAlign.center,
              style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.label, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
