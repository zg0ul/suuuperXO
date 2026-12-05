import 'package:material_ui/material_ui.dart';

class MetaBgWidget extends StatelessWidget {
  final double opacity;

  const MetaBgWidget({super.key, this.opacity = 0.04});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: CustomPaint(
        painter: _MetaBgPainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MetaBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final majorPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final minorPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    // Major grid lines at 1/3 and 2/3
    for (final t in [1 / 3.0, 2 / 3.0]) {
      canvas.drawLine(Offset(size.width * t, 0), Offset(size.width * t, size.height), majorPaint);
      canvas.drawLine(Offset(0, size.height * t), Offset(size.width, size.height * t), majorPaint);
    }

    // Minor grid lines (subdivisions within each third)
    for (int section = 0; section < 3; section++) {
      for (final sub in [1 / 3.0, 2 / 3.0]) {
        final x = (section + sub) / 3.0 * size.width;
        final yStart = section / 3.0 * size.height;
        final yEnd = (section + 1) / 3.0 * size.height;
        canvas.drawLine(Offset(x, yStart), Offset(x, yEnd), minorPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_MetaBgPainter old) => false;
}
