part of '../bottom_nav_widget.dart';

class _NavItem extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final Widget Function(Color) icon;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.active,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = active ? color : Colors.white.withValues(alpha: 0.3);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon(c),
              const SizedBox(height: AppSpacing.s4),
              Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: AppTypography.caption,
                  color: c,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
