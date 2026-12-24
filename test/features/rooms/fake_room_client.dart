import 'dart:async';

import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';

/// Plays the server for screen tests, signed in as `host`. Commands are recorded in [calls]; nothing changes
/// on screen until the test emits a room, just like the real app.
class FakeRoomClient implements RoomClient {
  final _rooms = StreamController<RoomUpdate>.broadcast();
  final calls = <String>[];
  final joinCommands = <String>[];
  List<String> joinFailures = [];
  int? previewSeconds;
  GameVariant? previewVariant = GameVariant.classic;

  /// Fails the invite lookup with this code, e.g. `unsupported_variant` for a room this build cannot play.
  String? previewFailure;
  String? previewCharacter;

  /// The variants sent with create, in order.
  final createdVariants = <GameVariant>[];

  /// Fails the next create with this code, e.g. `unknown_variant` from a server that cannot open the variant.
  String? createFailure;

  /// The mascots sent with create and join, in order.
  final characters = <String>[];
  bool failSave = false;

  @override
  String uid = 'host';

  @override
  String? activeRoomId;

  void emit(Map<String, Object?> room, {bool fromCache = false}) =>
      _rooms.add(RoomUpdate(snapshot: RoomSnapshot.fromWire(room), fromCache: fromCache));

  Future<void> close() => _rooms.close();

  /// Fails the room watch the way the real client does, e.g. `room_gone` once the server has purged the room.
  void fail(String code) => _rooms.addError(RoomFailure(code));

  RoomReceipt _receipt(String call) {
    calls.add(call);
    return const RoomReceipt(roomId: 'room', revision: 5, matchId: null, version: null);
  }

  @override
  Stream<RoomUpdate> watchRoom(String roomId) => _rooms.stream;

  @override
  Future<RoomPreview> previewRoom(String code) async {
    calls.add('preview $code');
    if (previewFailure case final code?) throw RoomFailure(code);
    return (turnSeconds: previewSeconds, hostCharacter: previewCharacter, variant: previewVariant);
  }

  @override
  Future<RoomReceipt> joinRoom({required String commandId, required String code, required String character}) async {
    characters.add(character);
    joinCommands.add(commandId);
    if (joinFailures.isNotEmpty) throw RoomFailure(joinFailures.removeAt(0));
    return _receipt('join $code');
  }

  @override
  Future<RoomReceipt> createRoom({
    required String commandId,
    required int? turnSeconds,
    required String character,
    required GameVariant variant,
  }) async {
    characters.add(character);
    createdVariants.add(variant);
    if (createFailure case final code?) throw RoomFailure(code);
    return _receipt('create $turnSeconds');
  }

  @override
  Future<RoomReceipt> startMatch({required String commandId, required String roomId}) async => _receipt('start');

  @override
  Future<RoomReceipt> resign({required String commandId, required String roomId, required String matchId}) async =>
      _receipt('resign');

  @override
  Future<RoomReceipt> voteRematch({
    required String commandId,
    required String roomId,
    required String matchId,
    required bool accept,
  }) async => _receipt('rematch $accept');

  @override
  Future<RoomReceipt> leaveRoom({required String commandId, required String roomId}) async => _receipt('leave');

  @override
  Future<void> saveActiveRoom(String? roomId) async {
    if (failSave) throw const RoomFailure('local-storage');
    activeRoomId = roomId;
  }

  @override
  Future<void> clearActiveRoom(String roomId) async => activeRoomId = null;

  @override
  Future<void> deleteOnlineData() async {
    calls.add('delete');
    activeRoomId = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A room as the server writes it.
Map<String, Object?> wireRoom({
  int revision = 1,
  String phase = 'waiting',
  String? guest = 'guest',
  int? turnSeconds,
  Map<String, Object?>? match,
  List<String> votes = const [],
  Object? hostCharacter,
  Object? guestCharacter,
  Object? variant,
}) => {
  'id': 'room',
  'revision': revision,
  'phase': phase,
  'hostUid': 'host',
  'guestUid': guest,
  'turnSeconds': turnSeconds,
  'inviteCode': 'ABCD1234',
  'createdAtMs': 0,
  'match': match,
  'rematchVotes': votes,
  // Rooms written before mascots were synced have no such fields.
  'hostCharacter': ?hostCharacter,
  'guestCharacter': ?guestCharacter,
  // Rooms written before variants have none, and are Classic.
  'variant': ?variant,
};

/// [moves] fills cells from the top-left board in order, as '.', 'X' or 'O'.
Map<String, Object?> wireMatch({
  String id = 'm1',
  String x = 'host',
  String o = 'guest',
  String moves = '',
  List<String>? boards,
  String turn = 'X',
  int? nextBoard,
  Object? winner,
  Map<String, Object?>? outcome,
  ({int moves, int resets, String? decidedBy})? resetRush,
}) => {
  'id': id,
  'version': 1,
  'xUid': x,
  'oUid': o,
  'deadlineMs': null,
  'outcome': outcome,
  'board': {
    'cells': moves.padRight(81, '.').split('').map((c) => c == '.' ? null : c).toList(),
    'boards': boards ?? List.filled(9, 'open'),
    'turn': turn,
    'nextBoard': nextBoard,
    'winner': winner,
    'lastMove': null,
    if (resetRush != null) ...{
      'variant': 'reset_rush',
      'moves': resetRush.moves,
      'resets': resetRush.resets,
      'decidedBy': resetRush.decidedBy,
    },
  },
};
