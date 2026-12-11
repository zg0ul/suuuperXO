part of '../locker_item_screen.dart';

/// The mascot large beside a board in its colours on the equipped theme, with chips to cycle its six expressions and
/// to swap its letter: the letter changes, the colour stays.
class _CharacterPreview extends HookConsumerWidget {
  const _CharacterPreview({required this.item});

  final CosmeticDefinition item;

  static const _boardWidth = 140.0;

  static String _stateLabel(AppLocalizations l10n, CharacterState state) => toBeginningOfSentenceCase(switch (state) {
    CharacterState.idle => l10n.characterStateIdle,
    CharacterState.thinking => l10n.characterStateThinking,
    CharacterState.surprised => l10n.characterStateSurprised,
    CharacterState.happy => l10n.characterStateHappy,
    CharacterState.victory => l10n.characterStateVictory,
    CharacterState.defeat => l10n.characterStateDefeat,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = useState(CharacterState.happy);
    final side = useState(Player.playerOne);
    return Column(
      children: [
        MatchColorsScope(
          mine: item.id,
          theirs: opponentCharacterFor(item.id),
          mySide: side.value,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: AppSpacing.s20,
              children: [
                CharacterView(characterId: item.id, state: state.value, side: side.value, size: AppSpacing.s80 * 2),
                SizedBox(
                  width: _boardWidth,
                  child: MiniBoard(board: stageBoard),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final s in CharacterState.values)
              TabChip(label: _stateLabel(l10n, s), selected: s == state.value, onTap: () => state.value = s),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            TabChip(
              label: l10n.lockerPlaysX,
              selected: side.value == Player.playerOne,
              onTap: () => side.value = Player.playerOne,
            ),
            TabChip(
              label: l10n.lockerPlaysO,
              selected: side.value == Player.playerTwo,
              onTap: () => side.value = Player.playerTwo,
            ),
          ],
        ),
      ],
    );
  }
}
