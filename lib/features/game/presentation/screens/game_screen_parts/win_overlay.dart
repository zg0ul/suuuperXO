part of '../game_screen.dart';

class _WinOverlay extends StatelessWidget {
  final GameState gameState;
  final GameParams params;
  final bool timedOut;
  final Color xColor;
  final Color oColor;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;

  const _WinOverlay({
    required this.gameState,
    required this.params,
    required this.timedOut,
    required this.xColor,
    required this.oColor,
    required this.onPlayAgain,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final isDraw = gameState.result == GameResult.tied;
    final isP1Win = gameState.result == GameResult.wonByPlayerOne;
    final winnerName = _playerName(context, params, isP1Win ? Player.playerOne : Player.playerTwo);
    final winnerColor = isP1Win ? xColor : oColor;
    final totalMoves = _movesPlayed(gameState);
    final xBoards = gameState.boards.where((b) => b.status == BoardStatus.wonByPlayerOne).length;
    final oBoards = gameState.boards.where((b) => b.status == BoardStatus.wonByPlayerTwo).length;

    return Container(
      color: AppTheme.bg.withValues(alpha: 0.85),
      alignment: Alignment.bottomCenter,
      child: Stack(
        children: [
          if (!isDraw)
            CustomPaint(
              painter: _ConfettiPainter(color: winnerColor),
              child: const SizedBox.expand(),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s28, AppSpacing.s24, AppSpacing.s36),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isDraw)
                    Text(
                      context.l10n.matchDraw,
                      style: GoogleFonts.spaceGrotesk(
                        fontWeight: FontWeight.w800,
                        fontSize: AppTypography.headlineLarge,
                        color: AppTheme.textSecondary,
                      ),
                    )
                  else ...[
                    Text(
                      timedOut ? context.l10n.timeUpWon(winnerName) : context.l10n.matchWon(winnerName),
                      style: GoogleFonts.spaceGrotesk(
                        fontWeight: FontWeight.w800,
                        fontSize: AppTypography.headlineLarge,
                        color: winnerColor,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s6),
                    Text(
                      context.l10n.matchDuration(totalMoves),
                      style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.bodySmall, color: AppTheme.textSecondary),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatChip(val: xBoards, label: context.l10n.boards, color: xColor),
                      const SizedBox(width: AppSpacing.s40),
                      _StatChip(val: oBoards, label: context.l10n.boards, color: oColor),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s28),
                  AppBtn(label: context.l10n.playAgain, onTap: onPlayAgain),
                  const SizedBox(height: AppSpacing.s10),
                  AppBtn(label: context.l10n.mainMenu, variant: BtnVariant.secondary, onTap: onMenu),
                ],
              ),
            ).animate().slideY(begin: 1, duration: 400.ms, curve: Curves.easeOutBack),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _ConfettiPainter extends CustomPainter {
  final Color color;

  static final _rng = Random(42);
  static final List<_Particle> _particles = List.generate(
    16,
    (i) => _Particle(
      x: _rng.nextDouble(),
      vy: 0.3 + _rng.nextDouble() * 0.4,
      size: 4 + _rng.nextDouble() * 6,
      rot: _rng.nextDouble() * 6.28,
      colorIdx: i % 4,
    ),
  );

  const _ConfettiPainter({required this.color});

  static const _colors = [AppTheme.amber, Colors.white, AppTheme.success];

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      final paint = Paint()..color = (p.colorIdx < _colors.length ? _colors[p.colorIdx] : color).withValues(alpha: 0.8);
      canvas.save();
      canvas.translate(p.x * size.width, p.vy * size.height * 0.6);
      canvas.rotate(p.rot);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

class _Particle {
  final double x;
  final double vy;
  final double size;
  final double rot;
  final int colorIdx;

  const _Particle({required this.x, required this.vy, required this.size, required this.rot, required this.colorIdx});
}
