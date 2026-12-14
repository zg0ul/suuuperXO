part of '../room_screen.dart';

/// The same match layout as a local game: players on top, the board as the hero, one control row below.
class _RoomMatchView extends HookConsumerWidget {
  const _RoomMatchView({
    super.key,
    required this.room,
    required this.variant,
    required this.match,
    required this.uid,
    required this.mine,
    required this.theirs,
    required this.state,
    required this.markChanged,
    required this.controller,
    required this.onLeave,
  });

  final RoomSnapshot room;

  /// The room's rules, known to this build.
  final GameVariant variant;
  final RoomMatch match;
  final String uid;

  /// The two mascots, as this phone shows them.
  final String mine;
  final String theirs;
  final RoomViewState state;

  /// A rematch handed this player the other letter.
  final bool markChanged;
  final RoomController controller;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final screenMuted = ref.watch(equippedBoardThemeProvider.select((t) => t.screenMuted));
    final me = match.playerFor(uid);
    final them = me == Player.playerOne ? Player.playerTwo : Player.playerOne;
    final outcome = match.outcome;
    final over = outcome != null;
    // The board can be decided a moment before the server confirms the outcome.
    final playing = !over && match.game.result == GameResult.inProgress;
    final myTurn = playing && match.game.currentPlayer == me;
    final theirTurn = playing && !myTurn;
    final moves = movesPlayed(match.game);
    final showResult = useState(false);
    // The jingle is for a match that ends while this screen watches it live. An old result reopened by Resume, a link
    // or an app restart stays quiet; its jingle played when it ended.
    final watchedItPlay = useRef(false);
    if (!over && state.fresh) watchedItPlay.value = true;
    final announceMark = markChanged && playing && !hasMarks(match.game, me);
    // A room keeps only the last move, so a friend's free move is explained while it is theirs to make.
    final freeMove = !playing
        ? null
        : freeMoveLine(
            l10n,
            coachNote(match.game, last: match.lastMove),
            toMove: match.game.currentPlayer,
            nameOf: (side) => side == me ? l10n.you : l10n.friend,
            free: isFreeMove(match.game),
            me: me,
          );

    // The winning line draws and is read before the result covers it.
    useEffect(() {
      if (!over) return null;
      final hold = outcome.reason == MatchEndReason.boardWin ? winLineHold : drawHold;
      final timer = Timer(hold, () => showResult.value = true);
      return timer.cancel;
    }, [over]);

    return Stack(
      children: [
        Positioned.fill(
          child: MatchSurface(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.none),
                    child: Semantics(
                      container: true,
                      explicitChildNodes: true,
                      liveRegion: true,
                      label: !playing ? null : (myTurn ? l10n.roomTurnYou : l10n.roomTurnOpponent),
                      child: Row(
                        spacing: AppSpacing.s8,
                        children: [
                          // You stay on the left even after a rematch swaps the marks.
                          Expanded(
                            child: PlayerIndicator(
                              name: l10n.you,
                              characterId: mine,
                              characterState: CharacterState.idle,
                              side: me,
                              active: myTurn,
                              status: myTurn ? l10n.turnYours : l10n.turnUpNext,
                            ),
                          ),
                          if (state.remainingSeconds case final seconds? when playing)
                            SpeedTimer(timer: seconds)
                          else
                            Text(
                              l10n.matchTurn(playing ? moves + 1 : moves),
                              style: AppTypography.style(
                                AppTypography.label,
                                weight: FontWeight.w600,
                                color: screenMuted,
                              ),
                            ),
                          Expanded(
                            child: PlayerIndicator(
                              name: l10n.friend,
                              characterId: theirs,
                              characterState: theirTurn ? CharacterState.thinking : CharacterState.idle,
                              side: them,
                              active: theirTurn,
                              status: theirTurn ? l10n.turnThinking : l10n.turnUpNext,
                              trailing: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // The friend picked the rules, so they stay named. Classic needs no name: it is what a room has
                  // always been.
                  if (variant != GameVariant.classic)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s4),
                      child: Text(
                        variantName(l10n, variant),
                        textAlign: TextAlign.center,
                        style: AppTypography.style(AppTypography.label, weight: FontWeight.w700, color: screenMuted),
                      ),
                    ),
                  _ConnectionStrip(
                    state: state,
                    controller: controller,
                    idle: announceMark
                        ? Semantics(
                            liveRegion: true,
                            child: SpeechBubble(
                              text: l10n.roomMarkChanged(me == Player.playerOne ? l10n.sideX : l10n.sideO),
                            ),
                          )
                        : switch (freeMove) {
                            final line? => FreeMoveBubble(text: line),
                            null => null,
                          },
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                        child: MetaBoardWidget(
                          game: match.game,
                          lastMove: match.lastMove,
                          onMove: state.canMove ? (board, cell) => unawaited(controller.move(board, cell)) : null,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s8),
                    child: StickerButton(
                      label: l10n.menu,
                      onPressed: over ? null : () => unawaited(_openMenu(context)),
                      variant: StickerVariant.accent,
                      size: StickerSize.medium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (over && showResult.value)
          // The takeover covers the board: screen readers must not reach the cells underneath.
          Positioned.fill(
            child: BlockSemantics(
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                child: _RoomResult(
                  room: room,
                  match: match,
                  outcome: outcome,
                  jingle: watchedItPlay.value,
                  uid: uid,
                  mine: mine,
                  theirs: theirs,
                  state: state,
                  controller: controller,
                  onLeave: onLeave,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    final choice = await showModalBottomSheet<_RoomMenuChoice>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _RoomMenu(),
    );
    if (!context.mounted) return;
    switch (choice) {
      case _RoomMenuChoice.home:
        context.go('/home');
      case _RoomMenuChoice.resign:
        await controller.resign();
      case null:
        break;
    }
  }
}
