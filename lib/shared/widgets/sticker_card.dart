import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';

/// A tactile surface: ink border and a solid offset shadow. With [onTap] it presses down like a
/// physical key (face drops, shadow shrinks) and plays a light haptic.
class StickerCard extends HookConsumerWidget {
  const StickerCard({
    super.key,
    required this.child,
    this.color = AppTheme.card,
    this.borderColor = AppTheme.ink,
    this.radius = AppSticker.radius,
    this.depth = AppSticker.shadow,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.onTap,
    this.semanticLabel,
    this.selected,
    this.haptic = true,
    this.height,
    this.width,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double radius;
  final double depth;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Announced to screen readers when the card is tappable; the visible content is then excluded.
  final String? semanticLabel;
  final bool? selected;
  final bool haptic;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pressed = useState(false);
    final drop = pressed.value && onTap != null ? (depth - 1).clamp(0.0, AppSticker.pressDrop) : 0.0;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppSticker.pressDuration;

    final face = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      // The face moves down into its shadow and the two margins always add up to [depth], so nothing around it shifts.
      margin: EdgeInsets.only(top: drop, bottom: depth - drop),
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: AppSticker.border),
        boxShadow: [BoxShadow(color: AppTheme.ink, offset: Offset(0, depth - drop))],
      ),
      child: child,
    );

    if (onTap == null) return face;

    return Semantics(
      // Its own node: a card alone in a row would otherwise take the row's width for screen readers.
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => pressed.value = true,
        onTapCancel: () => pressed.value = false,
        onTapUp: (_) => pressed.value = false,
        onTap: () {
          if (haptic) ref.read(hapticsProvider).place();
          onTap!();
        },
        child: face,
      ),
    );
  }
}
