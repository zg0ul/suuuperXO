part of '../settings_screen.dart';

/// Gives back what the player bought with their Apple or Google account, for example after a new phone.
class _RestorePurchasesRow extends ConsumerWidget {
  const _RestorePurchasesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(purchaseControllerProvider.select((s) => s.busy));
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: busy ? null : () => restorePurchases(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.storeRestore,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
              if (busy)
                const SizedBox.square(
                  dimension: AppSpacing.s20,
                  child: CircularProgressIndicator(strokeWidth: AppSpacing.s2, color: AppTheme.muted),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
