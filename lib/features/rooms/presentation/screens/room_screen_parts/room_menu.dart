part of '../room_screen.dart';

enum _RoomMenuChoice { home, resign }

/// Going Home keeps the seat (Resume Room returns to it); resigning asks once more, because it ends the match.
class _RoomMenu extends HookWidget {
  const _RoomMenu();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final confirming = useState(false);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: StickerCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s8,
            children: confirming.value
                ? [
                    Text(
                      l10n.roomConfirmResign,
                      textAlign: TextAlign.center,
                      style: AppTypography.style(
                        AppTypography.titleLarge,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      l10n.roomResignMessage,
                      textAlign: TextAlign.center,
                      style: AppTypography.style(AppTypography.bodyLarge, color: AppTheme.muted),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    StickerButton(
                      label: l10n.roomResign,
                      onPressed: () => Navigator.pop(context, _RoomMenuChoice.resign),
                      variant: StickerVariant.danger,
                      size: StickerSize.medium,
                    ),
                    StickerButton(
                      label: l10n.cancel,
                      onPressed: () => Navigator.pop(context),
                      variant: StickerVariant.secondary,
                      size: StickerSize.medium,
                    ),
                  ]
                : [
                    StickerButton(
                      label: l10n.backToHome,
                      onPressed: () => Navigator.pop(context, _RoomMenuChoice.home),
                      variant: StickerVariant.secondary,
                      size: StickerSize.medium,
                    ),
                    StickerButton(
                      label: l10n.roomResign,
                      onPressed: () => confirming.value = true,
                      variant: StickerVariant.danger,
                      size: StickerSize.medium,
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}
