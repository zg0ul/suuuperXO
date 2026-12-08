part of '../bottom_nav_widget.dart';

class _PlayItem extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _PlayItem({required this.label, required this.active, required this.color, required this.onTap});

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
        child: Column(
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: AppSpacing.s56,
              height: AppSpacing.s56,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppSpacing.s16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: active ? 0.4 : 0),
                  width: AppSpacing.s2,
                ),
                boxShadow: [if (active) BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: AppSpacing.s16)],
              ),
              child: Center(
                child: CustomPaint(size: const Size.square(AppSpacing.s24), painter: _PlayMarkPainter()),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              label,
              style: GoogleFonts.spaceGrotesk(
                fontSize: AppTypography.caption,
                color: active ? color : Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
