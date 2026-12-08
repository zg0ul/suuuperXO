import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'cell_parts/x_shape_widget.dart';
part 'cell_parts/o_shape_widget.dart';

class CellWidget extends ConsumerStatefulWidget {
  final CellState cellState;
  final int boardIndex;
  final int cellIndex;
  final VoidCallback? onTap;
  final bool isLast;
  final double cellSize;

  const CellWidget({
    super.key,
    required this.cellState,
    required this.boardIndex,
    required this.cellIndex,
    this.onTap,
    required this.cellSize,
    this.isLast = false,
  });

  @override
  ConsumerState<CellWidget> createState() => _CellWidgetState();
}

class _CellWidgetState extends ConsumerState<CellWidget> {
  // True only after this cell went empty -> marked as the latest move, so restored marks stay static.
  bool _pop = false;

  @override
  void didUpdateWidget(CellWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Unrelated rebuilds (timers, command receipts) must not cut a running pop short.
    if (oldWidget.cellState.owner == widget.cellState.owner && oldWidget.isLast == widget.isLast) return;
    _pop = widget.isLast && oldWidget.cellState.owner == null && widget.cellState.owner != null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;
    final owner = widget.cellState.owner;
    final tappable = owner == null && widget.onTap != null;

    final Color? lastHighlight = widget.isLast
        ? (owner == Player.playerOne ? xColor : oColor).withValues(alpha: 0.15)
        : null;

    return Semantics(
      label: context.l10n.boardCellSemantics(widget.boardIndex + 1, widget.cellIndex + 1, owner?.name ?? ''),
      button: tappable,
      enabled: tappable,
      onTap: tappable ? widget.onTap : null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: tappable ? widget.onTap : null,
        child: Container(
          decoration: BoxDecoration(color: lastHighlight, borderRadius: BorderRadius.circular(2)),
          child: Center(child: _buildSymbol(context, owner, xColor, oColor)),
        ),
      ),
    );
  }

  Widget _buildSymbol(BuildContext context, Player? owner, Color xColor, Color oColor) {
    if (owner == null) return const SizedBox.shrink();

    final color = owner == Player.playerOne ? xColor : oColor;
    final size = widget.cellSize * 0.55;
    final strokeWidth = widget.cellSize * 0.12;

    final symbol = owner == Player.playerOne
        ? XShapeWidget(color: color, size: size, strokeWidth: strokeWidth)
        : OShapeWidget(color: color, size: size, strokeWidth: strokeWidth);

    if (_pop && !MediaQuery.disableAnimationsOf(context)) {
      return symbol.animate().scale(begin: const Offset(0.4, 0.4), duration: 220.ms, curve: Curves.easeOutBack);
    }
    return symbol;
  }
}
