import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

enum RoomPhase { waiting, playing, finished, closed }

enum MatchEndReason {
  boardWin,

  /// Reset Rush: five captured boards.
  majority,

  /// Reset Rush: no open board left, more captured boards.
  mostBoards,
  draw,
  timeout,
  resign,
  expired,
}

/// What an invite code shows before joining. A null [turnSeconds] means untimed. A null [variant] is one this build
/// does not know: the invitation says to update instead of offering to join.
typedef RoomPreview = ({int? turnSeconds, String? hostCharacter, GameVariant? variant});

class RoomSnapshot {
  const RoomSnapshot({
    required this.id,
    required this.revision,
    required this.phase,
    required this.hostUid,
    required this.guestUid,
    required this.turnSeconds,
    required this.inviteCode,
    required this.createdAtMs,
    required this.rematchVotes,
    required this.match,
    this.rematchDeclinedBy,
    this.hostCharacter,
    this.guestCharacter,
    this.variant = GameVariant.classic,
  });

  /// The rules this room plays. Null when a newer app created it with a variant this build does not know: the room
  /// is shown as needing an update and never played as Classic.
  final GameVariant? variant;

  final String id;
  final int revision;
  final RoomPhase phase;
  final String hostUid;
  final String? guestUid;
  final int? turnSeconds;
  final String inviteCode;
  final int createdAtMs;
  final List<String> rematchVotes;
  final RoomMatch? match;
  final String? rematchDeclinedBy;

  /// Catalog ids of the mascots both players brought. Null when a player's app did not send one, and possibly
  /// unknown to this build.
  final String? hostCharacter;
  final String? guestCharacter;

  String? characterOf(String uid) => uid == hostUid ? hostCharacter : guestCharacter;

  String? friendCharacterOf(String uid) => uid == hostUid ? guestCharacter : hostCharacter;

  RoomSnapshot withMatch(RoomMatch match) => RoomSnapshot(
    id: id,
    revision: revision,
    phase: phase,
    hostUid: hostUid,
    guestUid: guestUid,
    turnSeconds: turnSeconds,
    inviteCode: inviteCode,
    createdAtMs: createdAtMs,
    rematchVotes: rematchVotes,
    match: match,
    rematchDeclinedBy: rematchDeclinedBy,
    hostCharacter: hostCharacter,
    guestCharacter: guestCharacter,
    variant: variant,
  );

  factory RoomSnapshot.fromWire(Map<String, Object?> wire) {
    final phase = _enumValue(wire['phase'], RoomPhase.values, 'phase');
    final variant = GameVariant.fromWire(wire['variant']);
    final matchWire = wire['match'];
    if (matchWire != null && matchWire is! Map) _invalid('match');
    // An unknown variant's board may not even have a shape this build understands, so it is not read at all.
    final match = matchWire == null || variant == null
        ? null
        : RoomMatch.fromWire(Map<String, Object?>.from(matchWire as Map));
    if ((phase == RoomPhase.playing || phase == RoomPhase.finished) && match == null && variant != null) {
      _invalid('match');
    }
    final turnSeconds = wire['turnSeconds'];
    if (turnSeconds != null && (turnSeconds is! int || !const {15, 30, 60}.contains(turnSeconds))) {
      _invalid('turnSeconds');
    }
    final votes = wire['rematchVotes'];
    if (votes is! List || votes.any((value) => value is! String)) _invalid('rematchVotes');
    return RoomSnapshot(
      id: _string(wire['id'], 'id'),
      revision: _positiveInt(wire['revision'], 'revision'),
      phase: phase,
      hostUid: _string(wire['hostUid'], 'hostUid'),
      guestUid: wire['guestUid'] == null ? null : _string(wire['guestUid'], 'guestUid'),
      turnSeconds: turnSeconds as int?,
      inviteCode: _string(wire['inviteCode'], 'inviteCode'),
      createdAtMs: _nonNegativeInt(wire['createdAtMs'], 'createdAtMs'),
      rematchVotes: List<String>.unmodifiable(votes.cast<String>()),
      match: match,
      rematchDeclinedBy: wire['rematchDeclinedBy'] == null
          ? null
          : _string(wire['rematchDeclinedBy'], 'rematchDeclinedBy'),
      hostCharacter: characterFromWire(wire['hostCharacter']),
      guestCharacter: characterFromWire(wire['guestCharacter']),
      variant: variant,
    );
  }
}

class RoomMatch {
  const RoomMatch({
    required this.id,
    required this.version,
    required this.xUid,
    required this.oUid,
    required this.deadlineMs,
    required this.outcome,
    required this.game,
    required this.lastMove,
  });

  final String id;
  final int version;
  final String xUid;
  final String oUid;
  final int? deadlineMs;
  final MatchOutcome? outcome;
  final GameState game;
  final ({int boardIdx, int cellIdx})? lastMove;

  Player playerFor(String uid) {
    if (uid == xUid) return Player.playerOne;
    if (uid == oUid) return Player.playerTwo;
    throw ArgumentError.value(uid, 'uid', 'Not a player in this match');
  }

  /// This match with a board the server has not confirmed yet. The version and outcome stay the server's.
  RoomMatch withUnconfirmedMove(GameState game, ({int boardIdx, int cellIdx}) move) => RoomMatch(
    id: id,
    version: version,
    xUid: xUid,
    oUid: oUid,
    deadlineMs: deadlineMs,
    outcome: outcome,
    game: game,
    lastMove: move,
  );

  factory RoomMatch.fromWire(Map<String, Object?> wire) {
    final board = wire['board'];
    if (board is! Map) _invalid('board');
    final boardWire = Map<String, Object?>.from(board);
    final cells = boardWire['cells'];
    final boards = boardWire['boards'];
    if (cells is! List || cells.length != 81) _invalid('board.cells');
    if (boards is! List || boards.length != 9) _invalid('board.boards');
    final cellOwners = cells.map((value) => _playerMark(value, 'board.cells')).toList();
    final statuses = boards.map((value) => _boardStatus(value)).toList();
    final turn = _playerMark(boardWire['turn'], 'board.turn');
    if (turn == null) _invalid('board.turn');
    final next = boardWire['nextBoard'];
    if (next != null && (next is! int || next < 0 || next > 8)) _invalid('board.nextBoard');
    final winner = switch (boardWire['winner']) {
      null => GameResult.inProgress,
      'X' => GameResult.wonByPlayerOne,
      'O' => GameResult.wonByPlayerTwo,
      'draw' => GameResult.tied,
      _ => _invalid('board.winner'),
    };
    final lastMoveWire = boardWire['lastMove'];
    ({int boardIdx, int cellIdx})? lastMove;
    if (lastMoveWire != null) {
      if (lastMoveWire is! Map) _invalid('board.lastMove');
      final move = Map<String, Object?>.from(lastMoveWire);
      final boardIdx = move['board'];
      final cellIdx = move['cell'];
      if (boardIdx is! int || boardIdx < 0 || boardIdx > 8 || cellIdx is! int || cellIdx < 0 || cellIdx > 8) {
        _invalid('board.lastMove');
      }
      lastMove = (boardIdx: boardIdx, cellIdx: cellIdx);
    }
    // Classic boards carry none of these; Reset Rush boards carry all of them.
    final boardVariant = GameVariant.fromWire(boardWire['variant']);
    if (boardVariant == null) _invalid('board.variant');
    final moves = boardWire['moves'];
    final resets = boardWire['resets'];
    if (boardVariant != GameVariant.classic && (moves is! int || moves < 0 || resets is! int || resets < 0)) {
      _invalid('board.moves');
    }
    final decidedBy = switch (boardWire['decidedBy']) {
      null => null,
      'line' => ResultReason.line,
      'majority' => ResultReason.majority,
      'most_boards' => ResultReason.mostBoards,
      'boards_full' => ResultReason.boardsFull,
      _ => _invalid('board.decidedBy'),
    };
    final deadline = wire['deadlineMs'];
    if (deadline != null && (deadline is! int || deadline < 0)) _invalid('deadlineMs');
    final outcomeWire = wire['outcome'];
    if (outcomeWire != null && outcomeWire is! Map) _invalid('outcome');
    MatchOutcome? outcome;
    if (outcomeWire != null) {
      final data = Map<String, Object?>.from(outcomeWire as Map);
      final reason = switch (data['reason']) {
        'board_win' => MatchEndReason.boardWin,
        'majority' => MatchEndReason.majority,
        'most_boards' => MatchEndReason.mostBoards,
        'draw' => MatchEndReason.draw,
        'timeout' => MatchEndReason.timeout,
        'resign' => MatchEndReason.resign,
        'expired' => MatchEndReason.expired,
        _ => _invalid('outcome.reason'),
      };
      final outcomeWinner = data['winner'];
      final player = _playerMark(outcomeWinner, 'outcome.winner');
      if (outcomeWinner != null && player == null) _invalid('outcome.winner');
      outcome = MatchOutcome(reason: reason, winner: player);
    }
    final outcomePlayer = outcome?.winner;
    final gameResult = winner != GameResult.inProgress
        ? winner
        : outcomePlayer == Player.playerOne
        ? GameResult.wonByPlayerOne
        : outcomePlayer == Player.playerTwo
        ? GameResult.wonByPlayerTwo
        : outcome?.reason == MatchEndReason.draw
        ? GameResult.tied
        : GameResult.inProgress;
    return RoomMatch(
      id: _string(wire['id'], 'match.id'),
      version: _positiveInt(wire['version'], 'match.version'),
      xUid: _string(wire['xUid'], 'match.xUid'),
      oUid: _string(wire['oUid'], 'match.oUid'),
      deadlineMs: deadline as int?,
      outcome: outcome,
      game: GameState(
        boards: List.generate(
          9,
          (index) => BoardState(
            cells: List.generate(9, (cell) => CellState(owner: cellOwners[index * 9 + cell])),
            status: statuses[index],
          ),
        ),
        currentPlayer: turn,
        nextBoardIndex: next as int?,
        status: outcome?.reason == MatchEndReason.expired ? GameStatus.abandoned : GameStatus.playing,
        result: gameResult,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        lastMoveAt: null,
        isOnline: true,
        variant: boardVariant,
        moveCount: moves is int ? moves : cellOwners.where((owner) => owner != null).length,
        resets: resets is int ? resets : 0,
        reason: decidedBy,
      ),
      lastMove: lastMove,
    );
  }
}

class MatchOutcome {
  const MatchOutcome({required this.reason, required this.winner});
  final MatchEndReason reason;
  final Player? winner;
}

/// Tolerant, unlike the rest of the wire: a mascot is decoration, so a bad value must never cost anyone the match.
String? characterFromWire(Object? value) => value is String ? value : null;

BoardStatus _boardStatus(Object? value) => switch (value) {
  'open' => BoardStatus.active,
  'X' => BoardStatus.wonByPlayerOne,
  'O' => BoardStatus.wonByPlayerTwo,
  'draw' => BoardStatus.tied,
  _ => _invalid('board.boards'),
};

Player? _playerMark(Object? value, String field) => switch (value) {
  null => null,
  'X' => Player.playerOne,
  'O' => Player.playerTwo,
  _ => _invalid(field),
};

T _enumValue<T extends Enum>(Object? value, List<T> values, String field) {
  for (final item in values) {
    if (item.name == value) return item;
  }
  return _invalid(field);
}

String _string(Object? value, String field) {
  if (value is! String || value.isEmpty) return _invalid(field);
  return value;
}

int _positiveInt(Object? value, String field) {
  if (value is! int || value < 1) return _invalid(field);
  return value;
}

int _nonNegativeInt(Object? value, String field) {
  if (value is! int || value < 0) return _invalid(field);
  return value;
}

Never _invalid(String field) => throw FormatException('Invalid room wire field: $field');
