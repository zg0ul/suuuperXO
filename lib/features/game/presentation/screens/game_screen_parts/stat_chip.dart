part of '../game_screen.dart';

class _StatChip extends StatelessWidget {
  final int val;
  final String label;
  final Color color;

  const _StatChip({required this.val, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.countValue(val),
          style: GoogleFonts.jetBrainsMono(
            fontWeight: FontWeight.w700,
            fontSize: AppTypography.headlineLarge,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.labelSmall, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}
