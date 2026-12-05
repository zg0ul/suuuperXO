import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';

part 'cell_parts/x_shape_widget.dart';
part 'cell_parts/o_shape_widget.dart';

class CellWidget extends ConsumerWidget {
  final CellState cellState;
  final VoidCallback? onTap;
  final bool isLast;
  final double cellSize;

  const CellWidget({super.key, required this.cellState, this.onTap, required this.cellSize, this.isLast = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;
    final owner = cellState.owner;

    final Color? lastHighlight = isLast ? (owner == Player.playerOne ? xColor : oColor).withValues(alpha: 0.15) : null;

    return GestureDetector(
      onTap: owner == null ? onTap : null,
      child: Container(
        decoration: BoxDecoration(color: lastHighlight, borderRadius: BorderRadius.circular(2)),
        child: Center(child: _buildSymbol(owner, xColor, oColor, isLast)),
      ),
    );
  }

  Widget _buildSymbol(Player? owner, Color xColor, Color oColor, bool animate) {
    if (owner == null) return const SizedBox.shrink();

    final color = owner == Player.playerOne ? xColor : oColor;
    final size = cellSize * 0.55;

    Widget symbol;
    if (owner == Player.playerOne) {
      symbol = XShapeWidget(color: color, size: size, strokeWidth: cellSize * 0.12);
    } else {
      symbol = OShapeWidget(color: color, size: size, strokeWidth: cellSize * 0.12);
    }

    if (animate) {
      return symbol.animate().scale(begin: const Offset(0.6, 0.6), duration: 150.ms, curve: Curves.easeOut);
    }
    return symbol;
  }
}

// Exported for reuse in board winner overlay
