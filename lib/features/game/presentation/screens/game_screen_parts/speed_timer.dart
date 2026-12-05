part of '../game_screen.dart';

class _SpeedTimer extends StatelessWidget {
  final int timer;
  final Color color;

  const _SpeedTimer({required this.timer, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        color: color.withValues(alpha: 0.07),
      ),
      child: Center(
        child: Text(
          context.l10n.countValue(timer),
          style: GoogleFonts.jetBrainsMono(
            fontWeight: FontWeight.w700,
            fontSize: AppTypography.titleSmall,
            color: color,
          ),
        ),
      ),
    );
  }
}
