part of '../stats_screen.dart';

class _StatCard extends StatelessWidget {
  final String label;
  final int val;
  final Color color;

  const _StatCard({required this.label, required this.val, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            context.l10n.countValue(val),
            style: GoogleFonts.jetBrainsMono(
              fontWeight: FontWeight.w700,
              fontSize: AppTypography.headline,
              color: color,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            label,
            style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.labelSmall, color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
