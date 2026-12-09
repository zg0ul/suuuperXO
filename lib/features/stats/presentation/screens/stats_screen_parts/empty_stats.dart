part of '../stats_screen.dart';

class _EmptyStats extends StatelessWidget {
  const _EmptyStats();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s32),
        child: StickerCard(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.noGamesYet,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                context.l10n.noGamesYetBody,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.bodySmall, color: AppTheme.muted, height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
