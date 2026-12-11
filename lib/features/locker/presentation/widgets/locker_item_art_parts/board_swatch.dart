part of '../locker_item_art.dart';

/// A board theme as a tiny board: its surface, grid and the two colours you and an opponent would wear on it.
class _BoardSwatch extends ConsumerWidget {
  const _BoardSwatch({required this.theme, required this.size});

  final BoardThemeDefinition theme;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final marks = matchColors(theme, mine: mine, theirs: opponentCharacterFor(mine)).marks;
    final mark = size * 0.22;
    Widget at(double x, double y, Player player) => Align(
      alignment: Alignment(x, y),
      child: SymbolView(player: player, color: player == Player.playerOne ? marks.x : marks.o, size: mark),
    );
    const near = 2 / 3;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.preview,
          borderRadius: BorderRadius.circular(AppSpacing.s12),
          border: Border.all(color: AppTheme.ink, width: AppSticker.border),
        ),
        child: CustomPaint(
          painter: _SwatchGridPainter(theme.ink),
          child: Stack(
            children: [
              at(-near, -near, Player.playerOne),
              at(near, -near, Player.playerTwo),
              at(0, 0, Player.playerOne),
              at(-near, near, Player.playerTwo),
              at(near, near, Player.playerOne),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwatchGridPainter extends CustomPainter {
  const _SwatchGridPainter(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ink.withValues(alpha: 0.3)
      ..strokeWidth = 1.5;
    for (var i = 1; i < 3; i++) {
      final dx = size.width * i / 3;
      final dy = size.height * i / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
    }
  }

  @override
  bool shouldRepaint(_SwatchGridPainter old) => old.ink != ink;
}
