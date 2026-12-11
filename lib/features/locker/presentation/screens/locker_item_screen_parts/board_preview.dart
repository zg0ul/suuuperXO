part of '../locker_item_screen.dart';

enum _BoardMode { mini, full }

/// Symbols, themes and effects shown on a board as if equipped. Mini board: tap cells to place alternating X/O
/// (so the placement effect plays). Full board: a fixed mid-game position of the real board widget.
class _BoardPreview extends HookConsumerWidget {
  const _BoardPreview({required this.item});

  final CosmeticDefinition item;

  static const _maxBoardWidth = 320.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final mode = useState(_BoardMode.mini);
    final cells = useState(emptyMiniCells());
    final lastMove = useState<({int boardIdx, int cellIdx})?>(null);
    final board = miniBoardState(cells.value);
    // A placement effect only plays on a move, and the full board is static, so it only gets the mini board.
    final hasFullBoard = item.category != CosmeticCategory.placementAnimation;
    final showFull = hasFullBoard && mode.value == _BoardMode.full;

    void place(int _, int cell) {
      if (cells.value[cell] != null || board.status != BoardStatus.active) return;
      final placed = cells.value.where((c) => c != null).length;
      cells.value = [...cells.value]..[cell] = placed.isEven ? Player.playerOne : Player.playerTwo;
      lastMove.value = (boardIdx: 0, cellIdx: cell);
      ref.read(hapticsProvider).place();
    }

    void reset() {
      cells.value = emptyMiniCells();
      lastMove.value = null;
    }

    return LockerPreviewScope(
      item: item,
      child: Column(
        children: [
          if (hasFullBoard) ...[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                TabChip(label: l10n.lockerMiniBoard, selected: !showFull, onTap: () => mode.value = _BoardMode.mini),
                TabChip(label: l10n.lockerFullBoard, selected: showFull, onTap: () => mode.value = _BoardMode.full),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
          ],
          // A theme dresses the players too, so show both before it is equipped.
          if (item.category == CosmeticCategory.boardTheme) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpacing.s16,
              children: [
                CharacterView(characterId: mine, side: Player.playerOne, size: AppSpacing.s80),
                CharacterView(characterId: opponentCharacterFor(mine), side: Player.playerTwo, size: AppSpacing.s80),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxBoardWidth),
            child: showFull
                ? AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.s20),
                      child: MetaBoardWidget(game: fullBoardFixture, lastMove: fullBoardLastMove),
                    ),
                  )
                : MiniBoard(board: board, lastMove: lastMove.value, onMove: place),
          ),
          if (!showFull) ...[
            const SizedBox(height: AppSpacing.s16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s12,
              runSpacing: AppSpacing.s8,
              children: [
                SpeechBubble(text: l10n.lockerTapHint),
                IntrinsicWidth(
                  child: StickerButton(
                    label: l10n.lockerReset,
                    icon: Icons.refresh_rounded,
                    size: StickerSize.small,
                    variant: StickerVariant.secondary,
                    expand: false,
                    onPressed: reset,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
