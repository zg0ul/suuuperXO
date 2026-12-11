part of '../settings_screen.dart';

/// Asks before deleting online data. Pops `true` to delete.
class _DeleteDataSheet extends StatelessWidget {
  const _DeleteDataSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: StickerCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s8,
            children: [
              Text(
                l10n.deleteOnlineDataTitle,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
              ),
              Text(
                l10n.deleteOnlineDataMessage,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.bodyLarge, color: AppTheme.muted),
              ),
              const SizedBox(height: AppSpacing.s4),
              StickerButton(
                label: l10n.deleteOnlineDataConfirm,
                onPressed: () => Navigator.pop(context, true),
                variant: StickerVariant.danger,
                size: StickerSize.medium,
              ),
              StickerButton(
                label: l10n.cancel,
                onPressed: () => Navigator.pop(context),
                variant: StickerVariant.secondary,
                size: StickerSize.medium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
