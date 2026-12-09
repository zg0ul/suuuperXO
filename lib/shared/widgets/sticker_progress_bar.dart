import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';

/// Rounded progress bar with an ink border. [label] (optional) is centred over the track.
class StickerProgressBar extends StatelessWidget {
  const StickerProgressBar({
    super.key,
    required this.value,
    this.label,
    this.color = AppTheme.teal,
    this.height = AppSpacing.s20,
  });

  final double value;
  final Widget? label;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 500);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.ink,
          borderRadius: BorderRadius.circular(height),
          border: Border.all(color: AppTheme.ink, width: AppSticker.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: v),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  builder: (_, t, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height)),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              ?label,
            ],
          ),
        ),
      ),
    );
  }
}
