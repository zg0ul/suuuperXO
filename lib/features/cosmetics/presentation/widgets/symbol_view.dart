import 'dart:math' as math;

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

part 'symbol_view_parts/brush_painter.dart';
part 'symbol_view_parts/gilded_painter.dart';
part 'symbol_view_parts/symbol_painters.dart';

/// Draws one mark in any symbol style. With no [styleId]/[color] it uses the equipped style and the
/// colour [player]'s marks have in this match. Pure presentation: [player] stays the canonical X/O.
class SymbolView extends ConsumerWidget {
  final Player player;
  final String? styleId;
  final double size;
  final Color? color;
  final double? strokeWidth;

  const SymbolView({super.key, required this.player, required this.size, this.styleId, this.color, this.strokeWidth});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = ref.watch(markColorsProvider);
    final String style = styleId ?? ref.watch(equippedSymbolStyleProvider);
    final isX = player == Player.playerOne;
    return CustomPaint(
      size: Size(size, size),
      painter: _SymbolPainter(
        isX: isX,
        style: style,
        color: color ?? (isX ? marks.x : marks.o),
        outline: ref.watch(equippedBoardThemeProvider).preview,
        strokeWidth: strokeWidth ?? size * 0.22,
      ),
    );
  }
}
