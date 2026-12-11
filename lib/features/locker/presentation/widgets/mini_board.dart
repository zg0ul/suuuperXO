import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';

/// One 3x3 board on the equipped theme's surface; fills the width it is given. Playable when [onMove] is set.
/// Reads theme, symbol style and placement from the providers, so a preview scope can swap them.
class MiniBoard extends ConsumerWidget {
  const MiniBoard({super.key, required this.board, this.lastMove, this.onMove});

  final BoardState board;
  final ({int boardIdx, int cellIdx})? lastMove;
  final void Function(int boardIndex, int cellIndex)? onMove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(equippedBoardThemeProvider);
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.preview,
          borderRadius: BorderRadius.circular(AppSpacing.s20),
          border: Border.all(color: AppTheme.ink, width: AppSticker.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s6),
          child: LayoutBuilder(
            // SmallBoardWidget only takes taps while "active", and active also tints the board amber. A lone
            // practice board has no legal-move rule to signal, so the tint is switched off for this scope.
            builder: (context, constraints) => ProviderScope(
              overrides: [equippedBoardThemeProvider.overrideWithValue(_untinted(theme))],
              child: SmallBoardWidget(
                board: board,
                boardIndex: 0,
                isActive: onMove != null && board.status == BoardStatus.active,
                boardSize: constraints.biggest.shortestSide,
                lastMove: lastMove,
                onMove: onMove,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static BoardThemeDefinition _untinted(BoardThemeDefinition t) => BoardThemeDefinition(
    id: t.id,
    preview: t.preview,
    you: t.you,
    them: t.them,
    charactersKeepColors: t.charactersKeepColors,
    ink: t.ink,
    activeFill: Colors.transparent,
    activeBorder: t.activeBorder,
    chromeYou: t.chromeYou,
    chromeThem: t.chromeThem,
  );
}
