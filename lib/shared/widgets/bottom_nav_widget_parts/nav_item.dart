part of '../bottom_nav_widget.dart';

const _navAnimation = Duration(milliseconds: 200);

Duration _navDuration(BuildContext context) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : _navAnimation;

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final duration = _navDuration(context);
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: active ? color : Colors.white.withValues(alpha: 0.35)),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, c, _) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: c, size: 24),
              const SizedBox(height: AppSpacing.s2),
              // Long translations shrink instead of wrapping on 320pt-wide phones.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: AppTypography.caption,
                    color: c,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: active ? AppSpacing.s16 : AppSpacing.none,
                height: AppSpacing.s3,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppSpacing.s2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
