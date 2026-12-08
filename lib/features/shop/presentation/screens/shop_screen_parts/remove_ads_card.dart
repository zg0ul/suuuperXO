part of '../shop_screen.dart';

/// Placeholder until the store purchase ships; deliberately has no action.
class _RemoveAdsCard extends ConsumerWidget {
  const _RemoveAdsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s18),
      margin: const EdgeInsets.only(bottom: AppSpacing.s20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [settings.xColor.withValues(alpha: 0.13), settings.oColor.withValues(alpha: 0.13)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: settings.xColor.withValues(alpha: 0.27)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.removeAds,
                  style: GoogleFonts.spaceGrotesk(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTypography.bodyLarge,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  context.l10n.removeAdsDescription,
                  style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.label, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            context.l10n.comingSoon,
            style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w700,
              fontSize: AppTypography.bodySmall,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
