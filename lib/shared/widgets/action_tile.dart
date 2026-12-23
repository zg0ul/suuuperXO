import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// A sticker button with an icon, a label and a line saying what it does, for secondary choices beside a primary
/// button.
class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final Color color;
  final VoidCallback onTap;

  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.hint,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: color,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      height: AppSpacing.s80 + AppSpacing.s10,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      onTap: onTap,
      semanticLabel: '$label. $hint',
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppTheme.ink, size: AppSpacing.s28),
              Text(
                label,
                maxLines: 1,
                style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: AppTheme.ink),
              ),
              Text(
                hint,
                maxLines: 1,
                style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w600, color: AppTheme.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
