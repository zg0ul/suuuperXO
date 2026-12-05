part of '../stats_screen.dart';

class _WinRing extends StatelessWidget {
  final int pct;
  final Color color;

  const _WinRing({required this.pct, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.s72,
      height: AppSpacing.s72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(72, 72),
            painter: _RingPainter(pct: pct, color: color),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.winPercentage(pct),
                style: GoogleFonts.jetBrainsMono(
                  fontWeight: FontWeight.w700,
                  fontSize: AppTypography.titleSmall,
                  color: color,
                ),
              ),
              Text(
                context.l10n.win,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: AppTypography.micro,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
