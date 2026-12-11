part of '../bottom_nav_widget.dart';

class _PlayItem extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PlayItem({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: StickerCard(
        width: AppSpacing.s64,
        height: AppSpacing.s64,
        radius: AppSticker.radius,
        depth: AppSticker.shadow,
        color: AppTheme.yellow,
        // The ink border vanishes against the ink bar, so the current tab gets a white ring instead.
        borderColor: active ? Colors.white : AppTheme.ink,
        padding: EdgeInsets.zero,
        onTap: onTap,
        semanticLabel: label,
        selected: active,
        // The bar already plays a selection haptic for tab changes; the sticker adds its own press haptic.
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.play_arrow_rounded, color: AppTheme.ink, size: AppSpacing.s32),
                Text(
                  label,
                  maxLines: 1,
                  style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w700, color: AppTheme.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
