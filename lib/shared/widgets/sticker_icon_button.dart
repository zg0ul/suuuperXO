import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// A small square sticker holding one icon, for the header of a screen.
class StickerIconButton extends StatelessWidget {
  const StickerIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconSize = AppSpacing.s24,
  });

  final IconData icon;

  /// Read out by screen readers.
  final String label;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: AppTheme.cardRaised,
      radius: AppSticker.radiusSm,
      depth: AppSticker.shadowSm,
      padding: EdgeInsets.zero,
      width: AppSpacing.s48,
      height: AppSpacing.s48,
      semanticLabel: label,
      onTap: onTap,
      child: Center(
        child: Icon(icon, color: Colors.white, size: iconSize),
      ),
    );
  }
}
