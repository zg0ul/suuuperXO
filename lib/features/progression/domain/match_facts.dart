import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// One small board captured during a match, seen from the player's side.
class Capture {
  const Capture({required this.board, required this.mine, required this.move});

  final int board;
  final bool mine;

  /// The match's move count when the capture was seen.
  final int move;

  @override
  bool operator ==(Object other) =>
      other is Capture && other.board == board && other.mine == mine && other.move == move;

  @override
  int get hashCode => Object.hash(board, mine, move);

  @override
  String toString() => 'Capture($board, ${mine ? 'mine' : 'theirs'} @$move)';
}

/// Follows which boards get captured, and in what order, across positions seen one after another: every position of
/// a local game, or the server snapshots an online room delivers.
///
/// Captured boards never change hands (Reset Rush only clears open and tied boards), so comparing two positions
/// shows every capture between them. The order stays known only if the first position had no captures yet and no
/// two captures arrived together; otherwise [captures] is null and nothing that depends on it is guessed.
class CaptureTracker {
  CaptureTracker(this.me);

  /// The player's own side.
  final Player me;

  final List<Player?> _owners = List.filled(9, null);
  final List<Capture> _captures = [];
  bool _started = false;
  bool _orderKnown = true;

  void observe(GameState position) {
    final fresh = <int>[];
    for (var i = 0; i < 9 && i < position.boards.length; i++) {
      final owner = _ownerOf(position.boards[i].status);
      if (owner != null && _owners[i] == null) {
        _owners[i] = owner;
        fresh.add(i);
      }
    }
    // Joined or reopened mid-match: captures already on the board have no known order.
    if (!_started && fresh.isNotEmpty) _orderKnown = false;
    // One move captures at most one board, so two at once means a position in between was missed.
    if (fresh.length > 1) _orderKnown = false;
    _started = true;
    for (final i in fresh) {
      _captures.add(Capture(board: i, mine: _owners[i] == me, move: position.moveCount));
    }
  }

  /// Null when the order is unknown.
  List<Capture>? get captures => _orderKnown ? List.unmodifiable(_captures) : null;

  static Player? _ownerOf(BoardStatus status) => switch (status) {
    BoardStatus.wonByPlayerOne => Player.playerOne,
    BoardStatus.wonByPlayerTwo => Player.playerTwo,
    _ => null,
  };
}

/// What happened in a finished match, from the player's side: everything rewards and achievements are judged on.
///
/// Fields that could not be observed are null, and the achievements that need them are skipped rather than guessed:
/// a result synced from the server has no board, and an online match joined mid-way has no capture order.
class MatchFacts {
  const MatchFacts({
    required this.variant,
    required this.opponent,
    required this.outcome,
    required this.moveCount,
    this.bot,
    this.boardOwners,
    this.captures,
  });

  /// Built from the final position. [me] is the player's side; for a same-device game, player one.
  factory MatchFacts.fromPosition(
    GameState finalPosition, {
    required Player me,
    required OpponentKind opponent,
    required MatchOutcome outcome,
    required int moveCount,
    BotDifficulty? bot,
    List<Capture>? captures,
  }) => MatchFacts(
    variant: finalPosition.variant,
    opponent: opponent,
    outcome: outcome,
    moveCount: moveCount,
    bot: bot,
    boardOwners: [
      for (final board in finalPosition.boards)
        switch (CaptureTracker._ownerOf(board.status)) {
          null => null,
          final owner => owner == me,
        },
    ],
    captures: captures,
  );

  final GameVariant variant;
  final OpponentKind opponent;

  /// Set only against the bot.
  final BotDifficulty? bot;
  final MatchOutcome outcome;
  final int moveCount;

  /// Per small board at the end: true when the player captured it, false when the opponent did, null when nobody.
  /// Null when the board was not seen.
  final List<bool?>? boardOwners;

  /// Every capture in order. Null when the order was not seen from the start.
  final List<Capture>? captures;

  bool get won => outcome == MatchOutcome.win;

  int? get boardsWon => boardOwners?.where((owner) => owner == true).length;
  int? get boardsLost => boardOwners?.where((owner) => owner == false).length;

  /// Null when unknown.
  bool? get lostABoard => boardsLost == null ? null : boardsLost! > 0;

  /// Null when unknown.
  bool? get capturedCenter => boardOwners == null ? null : boardOwners![4] == true;

  /// True once the opponent held two captured boards while the player held none. Null when the order is unknown.
  bool? get wasBehindTwoToNothing {
    final order = captures;
    if (order == null) return null;
    var mine = 0;
    var theirs = 0;
    for (final capture in order) {
      capture.mine ? mine++ : theirs++;
      if (theirs >= 2 && mine == 0) return true;
    }
    return false;
  }
}
