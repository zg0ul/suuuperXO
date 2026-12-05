part of '../splash_screen.dart';

class _ForceDiagram extends StatelessWidget {
  final Color xColor;
  final Color oColor;

  const _ForceDiagram({required this.xColor, required this.oColor});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(220, 160),
      painter: _ForcePainter(
        xColor: xColor,
        cellLabel: context.l10n.tutorialCellThree,
        boardLabel: context.l10n.tutorialBoardThree,
        textDirection: Directionality.of(context),
      ),
    );
  }
}
