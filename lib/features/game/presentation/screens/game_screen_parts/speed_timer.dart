part of '../game_screen.dart';

class _SpeedTimer extends StatelessWidget {
  final int timer;

  const _SpeedTimer({required this.timer});

  @override
  Widget build(BuildContext context) {
    // Last seconds turn the ring pink so the squeeze reads without a second element.
    final color = timer <= 5 ? AppTheme.pink : AppTheme.yellow;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        color: AppTheme.card,
      ),
      child: Center(
        child: Text(
          context.l10n.countValue(timer),
          style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}
