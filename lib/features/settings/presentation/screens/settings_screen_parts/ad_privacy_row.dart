part of '../settings_screen.dart';

/// Reopens the ad consent choices. Shown only where the consent message requires it (for example the EEA and UK).
class _AdPrivacyRow extends HookConsumerWidget {
  const _AdPrivacyRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = useState(false);

    Future<void> open() async {
      busy.value = true;
      await ref.read(interstitialControllerProvider).showPrivacyOptions();
      ref.invalidate(bannerAdsReadyProvider);
      if (context.mounted) busy.value = false;
    }

    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: busy.value ? null : open,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.adPrivacyChoices,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
