part of '../cell.dart';

class _XPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _XPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final padding = size.width * 0.18;
    canvas.drawLine(Offset(padding, padding), Offset(size.width - padding, size.height - padding), paint);
    canvas.drawLine(Offset(size.width - padding, padding), Offset(padding, size.height - padding), paint);
  }

  @override
  bool shouldRepaint(_XPainter old) => old.color != color;
}

class XShapeWidget extends StatelessWidget {
  final Color color;
  final double size;
  final double strokeWidth;

  const XShapeWidget({super.key, required this.color, required this.size, required this.strokeWidth});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _XPainter(color: color, strokeWidth: strokeWidth),
    );
  }
}
