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
        color: Colors.black.withValues(alpha: 0.7),
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s24, AppSpacing.s20, AppSpacing.s36),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.s20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                AppBtn(label: context.l10n.restart, variant: BtnVariant.secondary, onTap: onRestart),
                const SizedBox(height: AppSpacing.s10),
                AppBtn(label: context.l10n.quitToMenu, variant: BtnVariant.ghost, onTap: onQuit),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}
