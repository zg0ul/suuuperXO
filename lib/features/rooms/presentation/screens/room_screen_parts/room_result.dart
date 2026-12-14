part of '../room_screen.dart';

/// The shared results screen, with the rematch vote in place of "Play Again".
class _RoomResult extends ConsumerWidget {
  const _RoomResult({
    required this.room,
    required this.match,
    required this.outcome,
    required this.jingle,
    required this.uid,
    required this.mine,
    required this.theirs,
    required this.state,
    required this.controller,
    required this.onLeave,
  });

  final RoomSnapshot room;
  final RoomMatch match;
  final MatchOutcome outcome;

  /// Whether to play the win, lose or draw sound: only for a match that ended while the room was open.
  final bool jingle;
  final String uid;

  /// The two mascots, as this phone shows them.
  final String mine;
  final String theirs;
  final RoomViewState state;
  final RoomController controller;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final me = match.playerFor(uid);
    final winner = outcome.winner;
    final won = winner == me;

    final copy = switch (outcome.reason) {
      MatchEndReason.expired => (headline: l10n.roomExpiredMatch, subline: l10n.roomExpiredDetail),
      // The board says nothing about a resignation, so the usual recap would praise the wrong thing.
      MatchEndReason.resign => (
        headline: won ? l10n.resultYouWon : l10n.matchWon(l10n.friend),
        subline: won ? l10n.roomFriendResigned : l10n.roomYouResigned,
      ),
      _ => matchResultCopy(
        l10n,
        recapMatch(match.game, timedOut: outcome.reason == MatchEndReason.timeout),
        winnerName: won ? l10n.you : l10n.friend,
        winnerIsYou: won,
      ),
    };

    final closed = room.phase == RoomPhase.closed;
    final voted = room.rematchVotes.contains(uid);
    final friendVoted = room.rematchVotes.any((voter) => voter != uid);
    final error = state.error;
    final bubble = closed
        ? l10n.roomFriendLeft
        : error != null
        ? l10n.roomError(error)
        : !state.fresh
        ? l10n.roomReconnecting
        : voted
        ? l10n.roomRematchWaiting
        : friendVoted
        ? l10n.roomFriendWantsRematch
        : null;
    // Offline, leaving cannot reach the server; going Home must still work.
    final justGoHome = closed || !state.fresh || state.canRetry;

    ResultMascot mascot(String id, Player side) {
      final state = winner == null
          ? CharacterState.surprised
          : winner == side
          ? CharacterState.victory
          : CharacterState.defeat;
      return (characterId: id, state: state, side: side, size: won ? (side == me ? 168.0 : 84.0) : 120.0);
    }

    Future<void> rematch() async {
      // An allowed interstitial plays before the vote, so a rematch's turn clock never starts under it.
      await ref.read(interstitialControllerProvider).maybeShowAtBreak();
      await controller.voteRematch(accept: true);
    }

    return MatchResultView(
      celebrate: won,
      jingle: !jingle
          ? null
          : winner == null
          ? SoundEffect.draw
          : (won ? SoundEffect.win : SoundEffect.lose),
      headline: copy.headline,
      subline: copy.subline,
      left: mascot(mine, me),
      right: mascot(theirs, me == Player.playerOne ? Player.playerTwo : Player.playerOne),
      bubble: bubble,
      // Paid only for a match the server finished; shows once this phone has seen that.
      rewards: outcome.reason == MatchEndReason.expired ? null : RewardSummaryView(eventId: matchEventId(match.id)),
      playAgainLabel: state.canRetry
          ? l10n.roomRetry
          : friendVoted
          ? l10n.roomAcceptRematch
          : l10n.roomRematch,
      onPlayAgain: state.canRetry
          ? () => unawaited(controller.retry())
          : state.canAct && !voted && !closed
          ? () => unawaited(rematch())
          : null,
      menuLabel: justGoHome ? l10n.backToHome : l10n.roomLeave,
      onMenu: justGoHome
          ? () => context.go('/home')
          : state.canAct
          ? onLeave
          : null,
    );
  }
}
