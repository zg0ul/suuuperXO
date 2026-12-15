part of '../store_section.dart';

/// Shown instead of a price when the store cannot be reached: calm, with a way to try again.
class _UnavailableLine extends ConsumerWidget {
  const _UnavailableLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Row(
      children: [
        const Icon(Icons.cloud_off_rounded, color: AppTheme.muted, size: AppSpacing.s20),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Text(
            l10n.storeUnavailable,
            style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.muted),
          ),
        ),
        TextButton(
          onPressed: () => ref.invalidate(storeOffersProvider),
          child: Text(
            l10n.storeTryAgain,
            style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w700, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
