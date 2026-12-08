import 'package:material_ui/material_ui.dart';

/// How long the result UI waits after a win so the macro line stays readable.
const winLineHold = Duration(milliseconds: 600);

/// A draw draws no line, so its result UI follows after a short beat.
const drawHold = Duration(milliseconds: 300);

/// Draws a line through the centres of grid slots [line].first and [line].last
/// (a 3x3 grid filling the widget). Animates only when [animate] is true.
class WinLine extends StatelessWidget {
  final List<int> line;
  final Color color;
  final double strokeWidth;
  final Duration duration;
  final bool animate;

  const WinLine({
    super.key,
    required this.line,
    required this.color,
    required this.strokeWidth,
    required this.duration,
    required this.animate,
  });

  @override
  Widget build(BuildContext context) {
    final run = animate && !MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: run ? 0 : 1, end: 1),
        duration: run ? duration : Duration.zero,
        curve: Curves.easeOut,
        builder: (context, progress, _) => CustomPaint(
          size: Size.infinite,
          painter: _WinLinePainter(line: line, color: color, strokeWidth: strokeWidth, progress: progress),
        ),
      ),
    );
  }
}

class _WinLinePainter extends CustomPainter {
  final List<int> line;
  final Color color;
  final double strokeWidth;
  final double progress;

  const _WinLinePainter({required this.line, required this.color, required this.strokeWidth, required this.progress});

  Offset _center(int index, Size size) =>
      Offset((index % 3 + 0.5) * size.width / 3, (index ~/ 3 + 0.5) * size.height / 3);

  @override
  void paint(Canvas canvas, Size size) {
    final start = _center(line.first, size);
    final end = Offset.lerp(start, _center(line.last, size), progress)!;
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WinLinePainter old) => old.progress != progress || old.color != color || old.line != line;
}
