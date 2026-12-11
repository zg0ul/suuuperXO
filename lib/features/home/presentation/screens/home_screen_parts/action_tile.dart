part of '../home_screen.dart';

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: color,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      height: AppSpacing.s80 + AppSpacing.s16,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      onTap: onTap,
      semanticLabel: label,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppTheme.ink, size: AppSpacing.s32),
              const SizedBox(height: AppSpacing.s4),
              Text(
                label,
                maxLines: 1,
                style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: AppTheme.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
