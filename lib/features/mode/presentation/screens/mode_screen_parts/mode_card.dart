part of '../mode_screen.dart';

class _ModeCard extends StatelessWidget {
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModeCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: color,
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      padding: const EdgeInsets.all(AppSpacing.s16),
      onTap: onTap,
      semanticLabel: '$label. $description',
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(AppSpacing.s16)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: Icon(icon, color: color, size: AppSpacing.s32),
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.style(AppTypography.headlineSmall, weight: FontWeight.w700, color: AppTheme.ink),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  description,
                  style: AppTypography.style(
                    AppTypography.body,
                    weight: FontWeight.w500,
                    color: AppTheme.ink,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.ink, size: AppSpacing.s28),
        ],
      ),
    );
  }
}
