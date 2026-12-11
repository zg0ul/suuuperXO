part of '../stats_screen.dart';

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatTile({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      value: context.l10n.countValue(value),
      excludeSemantics: true,
      child: StickerCard(
        radius: AppSticker.radius,
        padding: const EdgeInsets.all(AppSpacing.s14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.style(
                  AppTypography.labelSmall,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                  letterSpacing: AppTypography.labelTracking,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.l10n.countValue(value),
                  style: AppTypography.style(AppTypography.metric, weight: FontWeight.w700, color: color, height: 1.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
