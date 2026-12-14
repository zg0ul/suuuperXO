part of '../locker_item_screen.dart';

enum _BoardMode { mini, full }

/// Symbols, themes and effects shown on a board as if equipped. Mini board: tap cells to place alternating X/O
/// (so the placement effect plays). Full board: a fixed mid-game position of the real board widget.
class _BoardPreview extends HookConsumerWidget {
  const _BoardPreview({required this.item, required this.viewportHeight});

  final CosmeticDefinition item;

  /// Height of the scrolling area the preview sits in. The board shrinks so the whole card fits there, so the
  /// tabs, board and tap hint are seen together even with a banner above.
  final double viewportHeight;

  static const _maxBoardWidth = 320.0;
  static const _minBoardWidth = 200.0;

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
    final hasMascots = item.category == CosmeticCategory.boardTheme;
    // Everything in the card but the board, in both modes, so switching tabs does not resize it: list and card
    // padding, the tabs, the mascots and the tap-hint row.
    final around =
        AppSpacing.s24 +
        AppSpacing.s32 +
        (hasFullBoard ? AppSpacing.s48 + AppSpacing.s16 : 0) +
        (hasMascots ? AppSpacing.s80 + AppSpacing.s16 : 0) +
        AppSpacing.s16 +
        AppSpacing.s48;
    final boardWidth = (viewportHeight - around).clamp(_minBoardWidth, _maxBoardWidth);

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
          if (hasMascots) ...[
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
            constraints: BoxConstraints(maxWidth: boardWidth),
            child: showFull
                ? AspectRatio(
                    aspectRatio: 1,
                    child: MetaBoardWidget(game: fullBoardFixture, lastMove: fullBoardLastMove),
                  )
                : MiniBoard(board: board, lastMove: lastMove.value, onMove: place),
          ),
          if (!showFull) ...[
            const SizedBox(height: AppSpacing.s16),
            // A plain hint beside the one button, so only the button looks tappable.
            Row(
              spacing: AppSpacing.s12,
              children: [
                Expanded(
                  child: Text(
                    l10n.lockerTapHint,
                    style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.muted),
                  ),
                ),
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
