import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/shared/widgets/light_surface.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

enum StickerVariant { primary, secondary, accent, danger }

enum StickerSize { large, medium, small }

/// The app's button. One [StickerVariant.primary] (yellow) per screen; a null [onPressed] renders the disabled style,
/// pale on a [LightSurface].
class StickerButton extends StatelessWidget {
  const StickerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = StickerVariant.primary,
    this.size = StickerSize.large,
    this.icon,
    this.expand = true,
    this.trailing,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final StickerVariant variant;
  final StickerSize size;
  final IconData? icon;
  final bool expand;

  /// Follows the label in its text style, such as a price. Give a [semanticLabel] that says it in words.
  final Widget? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final onLight = disabled && LightSurface.of(context);
    final disabledFill = onLight ? AppTheme.disabledFillLight : AppTheme.disabledFill;
    final fill = disabled
        ? disabledFill
        : switch (variant) {
            StickerVariant.primary => AppTheme.yellow,
            StickerVariant.secondary => Colors.white,
            StickerVariant.accent => AppTheme.periwinkle,
            StickerVariant.danger => AppTheme.pink,
          };
    final ink = disabled ? (onLight ? AppTheme.disabledInkLight : AppTheme.disabledInk) : AppTheme.ink;
    final (height, radius, depth, fontSize, iconSize) = switch (size) {
      StickerSize.large => (74.0, AppSticker.radiusLg, AppSticker.shadowLg, AppTypography.buttonLarge, 28.0),
      StickerSize.medium => (56.0, AppSticker.radius, AppSticker.shadow, AppTypography.titleSmall, 22.0),
      StickerSize.small => (44.0, AppSticker.radiusSm, AppSticker.shadowSm, AppTypography.bodySmall, 18.0),
    };

    final style = AppTypography.style(fontSize, weight: FontWeight.w700, color: ink);

    final button = StickerCard(
      color: fill,
      borderColor: disabled ? disabledFill : AppTheme.ink,
      radius: radius,
      depth: disabled ? AppSticker.shadowSm : depth,
      height: height,
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      child: Center(
        // Shrinks instead of wrapping so long translations and large text scales never overflow.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, color: ink, size: iconSize), const SizedBox(width: AppSpacing.s8)],
              Text(label, maxLines: 1, style: style),
              if (trailing case final trailing?) ...[
                const SizedBox(width: AppSpacing.s10),
                DefaultTextStyle.merge(style: style, child: trailing),
              ],
            ],
          ),
        ),
      ),
    );
    if (!disabled) return button;
    // The card only labels itself when it can be tapped.
    return Semantics(
      button: true,
      enabled: false,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: button,
    );
  }
}
