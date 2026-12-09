part of '../game_screen.dart';

class _MenuModal extends StatelessWidget {
  final VoidCallback onDismiss;
  final VoidCallback onRestart;
  final VoidCallback onQuit;

  const _MenuModal({required this.onDismiss, required this.onRestart, required this.onQuit});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onDismiss,
      child: Container(
        color: AppTheme.ink.withValues(alpha: 0.7),
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () {},
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: StickerCard(
                color: AppTheme.card,
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s8,
                  children: [
                    StickerButton(label: context.l10n.restart, onPressed: onRestart, variant: StickerVariant.secondary),
                    StickerButton(
                      label: context.l10n.quitToMenu,
                      onPressed: onQuit,
                      variant: StickerVariant.danger,
                      size: StickerSize.medium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}
