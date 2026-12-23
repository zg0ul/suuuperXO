part of '../bottom_nav_widget.dart';

class _NavItem extends HookWidget {
  final String label;
  final String semanticLabel;
  final IconData icon;
  final bool active;
  final bool dot;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.active,
    required this.dot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pressed = useState(false);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 180);
    final color = active ? AppTheme.ink : AppTheme.muted;

    return Semantics(
      button: true,
      selected: active,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        onTapDown: (_) => pressed.value = true,
        onTapUp: (_) => pressed.value = false,
        onTapCancel: () => pressed.value = false,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: pressed.value ? 0.9 : 1,
          duration: reduce ? Duration.zero : AppSticker.pressDuration,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: AppSpacing.s80,
              height: AppSpacing.s56 - AppSpacing.s4,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
              decoration: BoxDecoration(
                color: active ? AppTheme.yellow : AppTheme.yellow.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(AppSpacing.s18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(icon, color: color, size: AppSpacing.s28),
                      if (dot)
                        PositionedDirectional(
                          top: -AppSpacing.s2,
                          end: -AppSpacing.s3,
                          child: Container(
                            width: AppSpacing.s12,
                            height: AppSpacing.s12,
                            decoration: BoxDecoration(
                              color: AppTheme.pink,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.ink, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Long translations shrink instead of wrapping on 320pt-wide phones.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w700, color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
