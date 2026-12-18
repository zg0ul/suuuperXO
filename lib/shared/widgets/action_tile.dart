import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// A square-ish sticker button with an icon over a one-line label, for secondary choices beside a primary button.
class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const ActionTile({super.key, required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: color,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      height: AppSpacing.s80 + AppSpacing.s16,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      onTap: onTap,
      semanticLabel: label,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppTheme.ink, size: AppSpacing.s32),
              const SizedBox(height: AppSpacing.s4),
              Text(
                label,
                maxLines: 1,
                style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: AppTheme.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
