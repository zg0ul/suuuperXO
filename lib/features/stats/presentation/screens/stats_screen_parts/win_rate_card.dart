part of '../stats_screen.dart';

class _WinRateCard extends StatelessWidget {
  final int percent;

  const _WinRateCard({required this.percent});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StickerCard(
      color: AppTheme.yellow,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.winRate.toUpperCase(),
            style: AppTypography.style(
              AppTypography.label,
              weight: FontWeight.w700,
              color: AppTheme.ink,
              letterSpacing: AppTypography.tabTracking,
            ),
          ),
          Text(
            l10n.winPercentage(percent),
            style: AppTypography.style(
              AppTypography.display,
              weight: FontWeight.w700,
              color: AppTheme.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.s10),
          StickerProgressBar(value: percent / 100),
        ],
      ),
    );
  }
}
