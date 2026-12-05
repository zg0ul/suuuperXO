part of '../splash_screen.dart';

class _MetaDiagram extends StatelessWidget {
  final Color xColor;
  final Color oColor;

  const _MetaDiagram({required this.xColor, required this.oColor});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(180, 180),
      painter: _MetaPainter(xColor: xColor, oColor: oColor),
    );
  }
}
