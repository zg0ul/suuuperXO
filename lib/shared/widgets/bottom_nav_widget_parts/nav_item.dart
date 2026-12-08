part of '../bottom_nav_widget.dart';

class _NavItem extends HookWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({required this.label, required this.icon, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pressed = useState(false);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 180);
    final color = active ? AppTheme.yellow : AppTheme.muted;

    return Semantics(
      button: true,
      selected: active,
      label: label,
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
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s8),
              decoration: BoxDecoration(
                color: active ? AppTheme.cardRaised : Colors.transparent,
                borderRadius: BorderRadius.circular(AppSticker.radiusSm),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: AppSpacing.s28),
                  const SizedBox(height: AppSpacing.s2),
                  // Long translations shrink instead of wrapping on 320pt-wide phones.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w600, color: color),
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
