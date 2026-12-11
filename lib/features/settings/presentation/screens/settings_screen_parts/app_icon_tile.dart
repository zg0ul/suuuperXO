part of '../settings_screen.dart';

class _AppIconTile extends StatelessWidget {
  final AppIcon icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AppIconTile({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StickerCard(
          width: AppSpacing.s72,
          height: AppSpacing.s72,
          padding: EdgeInsets.zero,
          borderColor: selected ? AppTheme.yellow : AppTheme.ink,
          semanticLabel: label,
          selected: selected,
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSticker.radius - AppSticker.border),
            child: SvgPicture.asset(icon.asset),
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        // The button above already announces the name.
        ExcludeSemantics(
          child: Text(
            label,
            style: AppTypography.style(
              AppTypography.body,
              weight: FontWeight.w600,
              color: selected ? AppTheme.yellow : AppTheme.muted,
            ),
          ),
        ),
      ],
    );
  }
}
