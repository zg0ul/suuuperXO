part of '../small_board.dart';

class _WinnerOverlay extends StatelessWidget {
  final BoardStatus status;
  final Color xColor;
  final Color oColor;
  final double boardSize;
  final double radius;

  const _WinnerOverlay({
    required this.status,
    required this.xColor,
    required this.oColor,
    required this.boardSize,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    if (status == BoardStatus.tied) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Center(
          child: Container(
            width: boardSize * 0.4,
            height: 3,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      );
    }

    final isX = status == BoardStatus.wonByPlayerOne;
    final color = isX ? xColor : oColor;
    final symbolSize = boardSize * 0.55;
    final strokeWidth = boardSize * 0.11;

    return Container(
      decoration: BoxDecoration(color: color.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(radius)),
      child: Center(
        child: isX
            ? XShapeWidget(color: color, size: symbolSize, strokeWidth: strokeWidth)
            : OShapeWidget(color: color, size: symbolSize, strokeWidth: strokeWidth),
      ),
    );
  }
}
