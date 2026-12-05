part of '../cell.dart';

class _OPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _OPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.34, paint);
  }

  @override
  bool shouldRepaint(_OPainter old) => old.color != color;
}

class OShapeWidget extends StatelessWidget {
  final Color color;
  final double size;
  final double strokeWidth;

  const OShapeWidget({super.key, required this.color, required this.size, required this.strokeWidth});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _OPainter(color: color, strokeWidth: strokeWidth),
    );
  }
}
