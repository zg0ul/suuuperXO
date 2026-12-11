import 'package:flutter_animate/flutter_animate.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/l10n/l10n.dart';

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
  // Snapshotted when the mark lands: a later loadout change must not swap (and so replay) the running effect.
  String? _placement;

  @override
  void didUpdateWidget(CellWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Unrelated rebuilds (timers, command receipts) must not cut a running pop short.
    if (oldWidget.cellState.owner == widget.cellState.owner && oldWidget.isLast == widget.isLast) return;
    _pop = widget.isLast && oldWidget.cellState.owner == null && widget.cellState.owner != null;
    if (_pop) _placement = ref.read(equippedPlacementProvider);
  }

  @override
  Widget build(BuildContext context) {
    final marks = ref.watch(markColorsProvider);
    final xColor = marks.x;
    final oColor = marks.o;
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

    // ponytail: online rooms draw both marks with the LOCAL player's style/theme; opponent cosmetics sync later.
    final symbol = SymbolView(
      player: owner,
      styleId: ref.watch(equippedSymbolStyleProvider),
      color: color,
      size: size,
      strokeWidth: strokeWidth,
    );

    if (_pop && !MediaQuery.disableAnimationsOf(context)) {
      final fx = symbol.animate();
      return switch (_placement) {
        CosmeticIds.placeStamp =>
          fx
              .scale(begin: const Offset(1.4, 1.4), duration: 140.ms, curve: Curves.easeIn)
              .rotate(begin: -0.03, end: 0, duration: 140.ms, curve: Curves.easeOut),
        _ => fx.scale(begin: const Offset(0.4, 0.4), duration: 220.ms, curve: Curves.easeOutBack),
      };
    }
    return symbol;
  }
}
