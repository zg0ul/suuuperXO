import 'dart:math';

import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';

class RoomFailure implements Exception {
  const RoomFailure(this.code);

  final String code;

  @override
  String toString() => 'RoomFailure($code)';
}

abstract interface class RoomClient {
  String get uid;
  String? get activeRoomId;

  Future<void> saveActiveRoom(String? roomId);
  Future<void> clearActiveRoom(String roomId);

  /// Deletes this player's online identity and everything the server keeps about them, then forgets the
  /// session on this phone. The next online game starts as a new guest.
  Future<void> deleteOnlineData();
  Stream<RoomUpdate> watchRoom(String roomId);
  Future<int> getRoomClock(String roomId);

  /// Fails with `unsupported_variant` when the room plays a variant this build does not have.
  Future<RoomPreview> previewRoom(String code);

  /// [character] is the mascot the friend will see. Fails with `unknown_variant` when the server cannot open a room
  /// of [variant], rather than opening a Classic one in its place.
  Future<RoomReceipt> createRoom({
    required String commandId,
    required int? turnSeconds,
    required String character,
    required GameVariant variant,
  });

  /// Fails with `unsupported_variant` when the room plays a variant this build does not have.
  Future<RoomReceipt> joinRoom({required String commandId, required String code, required String character});
  Future<RoomReceipt> startMatch({required String commandId, required String roomId});
  Future<RoomReceipt> submitMove({
    required String commandId,
    required String roomId,
    required String matchId,
    required int expectedVersion,
    required int board,
    required int cell,
  });
  Future<RoomReceipt> resign({required String commandId, required String roomId, required String matchId});
  Future<RoomReceipt> voteRematch({
    required String commandId,
    required String roomId,
    required String matchId,
    required bool accept,
  });
  Future<RoomReceipt> leaveRoom({required String commandId, required String roomId});
}

class RoomUpdate {
  const RoomUpdate({required this.snapshot, required this.fromCache});

  final RoomSnapshot snapshot;
  final bool fromCache;
}

class RoomReceipt {
  const RoomReceipt({required this.roomId, required this.revision, required this.matchId, required this.version});

  final String roomId;
  final int revision;
  final String? matchId;
  final int? version;

  factory RoomReceipt.fromWire(Object? value) {
    if (value is! Map) throw const FormatException('Invalid room receipt');
    final wire = Map<String, Object?>.from(value);
    final roomId = wire['roomId'];
    final revision = wire['revision'];
    final matchId = wire['matchId'];
    final version = wire['version'];
    if (roomId is! String ||
        roomId.isEmpty ||
        revision is! int ||
        revision < 1 ||
        (matchId != null && matchId is! String) ||
        (version != null && version is! int)) {
      throw const FormatException('Invalid room receipt');
    }
    return RoomReceipt(roomId: roomId, revision: revision, matchId: matchId as String?, version: version as int?);
  }
}

/// Opaque idempotency key for one client command.
String newRoomCommandId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}
