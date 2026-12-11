import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';

void main() {
  test('decodes a confirmed turn and the move that sent the opponent there', () {
    final snapshot = RoomSnapshot.fromWire(_playingRoom());
    final match = snapshot.match!;

    expect(snapshot.phase, RoomPhase.playing);
    expect(snapshot.revision, 4);
    expect(match.playerFor('guest'), Player.playerTwo);
    expect(match.game.boards[0].cells[4].owner, Player.playerOne);
    expect(match.game.currentPlayer, Player.playerTwo);
    expect(match.game.nextBoardIndex, 4);
    expect(match.lastMove, (boardIdx: 0, cellIdx: 4));
  });

  test('keeps a timeout result distinct from a board win', () {
    final data = _playingRoom();
    final match = data['match']! as Map<String, Object?>;
    match['outcome'] = <String, Object?>{'reason': 'timeout', 'winner': 'X'};
    data['phase'] = 'finished';

    final snapshot = RoomSnapshot.fromWire(data);

    expect(snapshot.match!.outcome!.reason, MatchEndReason.timeout);
    expect(snapshot.match!.game.result, GameResult.wonByPlayerOne);
  });

  test('rejects a confirmed snapshot with an invalid destination', () {
    final data = _playingRoom();
    final match = data['match']! as Map<String, Object?>;
    (match['board']! as Map<String, Object?>)['nextBoard'] = 9;

    expect(() => RoomSnapshot.fromWire(data), throwsFormatException);
  });

  test('decodes the terminal draw marker', () {
    final data = _playingRoom();
    final match = data['match']! as Map<String, Object?>;
    (match['board']! as Map<String, Object?>)['winner'] = 'draw';
    match['outcome'] = <String, Object?>{'reason': 'draw', 'winner': null};
    data['phase'] = 'finished';

    expect(RoomSnapshot.fromWire(data).match!.game.result, GameResult.tied);
  });

  test('rejects malformed marks, dimensions, versions, and phases', () {
    final badMarks = _playingRoom();
    (badMarks['match']! as Map<String, Object?>)['board'] = <String, Object?>{
      ...((badMarks['match']! as Map<String, Object?>)['board']! as Map<String, Object?>),
      'turn': 'Z',
    };
    expect(() => RoomSnapshot.fromWire(badMarks), throwsFormatException);

    final badSize = _playingRoom();
    final match = badSize['match']! as Map<String, Object?>;
    (match['board']! as Map<String, Object?>)['cells'] = List<String?>.filled(80, null);
    expect(() => RoomSnapshot.fromWire(badSize), throwsFormatException);

    final badVersion = _playingRoom();
    (badVersion['match']! as Map<String, Object?>)['version'] = 0;
    expect(() => RoomSnapshot.fromWire(badVersion), throwsFormatException);

    final badPhase = _playingRoom()..['phase'] = 'starting';
    expect(() => RoomSnapshot.fromWire(badPhase), throwsFormatException);
  });

  test('decodes nullable deadlines and recognized timeout outcomes', () {
    final data = _playingRoom();
    final match = data['match']! as Map<String, Object?>;
    match['deadlineMs'] = 1234;
    match['outcome'] = <String, Object?>{'reason': 'timeout', 'winner': 'O'};
    data['phase'] = 'finished';

    final decoded = RoomSnapshot.fromWire(data).match!;
    expect(decoded.deadlineMs, 1234);
    expect(decoded.outcome!.winner, Player.playerTwo);
  });
}

Map<String, Object?> _playingRoom() {
  final cells = List<String?>.filled(81, null);
  cells[4] = 'X';
  return {
    'id': 'room',
    'phase': 'playing',
    'revision': 4,
    'hostUid': 'host',
    'guestUid': 'guest',
    'turnSeconds': null,
    'inviteCode': 'ABCDEFGH',
    'createdAtMs': 1000,
    'rematchVotes': <String>[],
    'match': <String, Object?>{
      'id': 'match',
      'version': 2,
      'xUid': 'host',
      'oUid': 'guest',
      'deadlineMs': null,
      'outcome': null,
      'board': <String, Object?>{
        'cells': cells,
        'boards': List.filled(9, 'open'),
        'turn': 'O',
        'nextBoard': 4,
        'winner': null,
        'lastMove': <String, Object?>{'board': 0, 'cell': 4},
      },
    },
  };
}
