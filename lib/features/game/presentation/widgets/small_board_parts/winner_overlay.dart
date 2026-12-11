part of '../small_board.dart';

class _WinnerOverlay extends StatelessWidget {
  static const _duration = Duration(milliseconds: 250);

  final BoardStatus status;
  final int boardIndex;
  final bool animate;
  final Duration delay;
  final Color xColor;
  final Color oColor;
  final Color ink;
  final Color surface;
  final double boardSize;
  final double radius;

  const _WinnerOverlay({
    required this.status,
    required this.boardIndex,
    required this.animate,
    required this.delay,
    required this.xColor,
    required this.oColor,
    required this.ink,
    required this.surface,
    required this.boardSize,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = boardIndex + 1;
    final isTied = status == BoardStatus.tied;
    final isX = status == BoardStatus.wonByPlayerOne;
    final overlay = Semantics(
      container: true,
      excludeSemantics: true,
      label: isTied
          ? l10n.boardTiedSemantics(board)
          : l10n.boardWonSemantics(board, (isX ? Player.playerOne : Player.playerTwo).name),
      child: isTied ? _tied() : _won(isX),
    );
    if (!animate || MediaQuery.disableAnimationsOf(context)) return overlay;

    final fade = overlay.animate(delay: delay).fadeIn(duration: _duration);
    return isTied ? fade : fade.scale(begin: const Offset(0.8, 0.8), duration: _duration, curve: Curves.easeOutBack);
  }

  Widget _tied() => Container(
    decoration: BoxDecoration(color: ink.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(radius)),
    child: Center(
      child: Container(
        width: boardSize * 0.4,
        height: 3,
        decoration: BoxDecoration(color: ink.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(2)),
      ),
    ),
  );

  Widget _won(bool isX) {
    final color = isX ? xColor : oColor;
    final symbolSize = boardSize * 0.55;
    final strokeWidth = boardSize * 0.11;

    return Container(
      // Opaque on purpose: the cell marks underneath must not show through.
      decoration: BoxDecoration(color: wonTileFill(surface, color), borderRadius: BorderRadius.circular(radius)),
      child: Center(
        child: SymbolView(
          player: isX ? Player.playerOne : Player.playerTwo,
          color: color,
          size: symbolSize,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}
