import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/rooms/presentation/providers/room_providers.dart';

void main() {
  late _RoomClient client;
  late ProviderContainer container;
  late RoomController controller;

  setUp(() async {
    client = _RoomClient();
    container = ProviderContainer(overrides: [roomClientProvider.overrideWith((ref) async => client)]);
    await container.read(roomClientProvider.future);
    // Keep the auto-dispose family alive for the whole test, as a mounted screen would.
    container.listen(onlineRoomProvider('room'), (_, _) {});
    controller = container.read(onlineRoomProvider('room').notifier);
  });

  tearDown(() async {
    container.dispose();
    await client.rooms.close();
  });

  test('cached and older revisions cannot restore move input', () {
    client.emit(5, fromCache: true);
    expect(controller.view.canMove, isFalse);

    client.emit(4);
    expect(controller.view.snapshot?.revision, 5);
    expect(controller.view.canMove, isFalse);

    client.emit(5);
    expect(controller.view.canMove, isTrue);
  });

  test('an ambiguous retry reuses its command ID and waits for the confirmed revision', () async {
    client.emit(5);
    await controller.move(0, 4);
    expect(controller.view.canRetry, isTrue);
    expect(controller.view.canMove, isFalse);

    await controller.retry();
    expect(client.commands, [client.commands.first, client.commands.first]);
    expect(controller.view.canMove, isFalse);

    client.emit(6);
    expect(controller.view.canMove, isTrue);
    expect(controller.view.canRetry, isFalse);
  });
}

class _RoomClient implements RoomClient {
  final rooms = StreamController<RoomUpdate>.broadcast(sync: true);
  final commands = <String>[];

  @override
  String get uid => 'host';

  @override
  Stream<RoomUpdate> watchRoom(String roomId) => rooms.stream;

  @override
  Future<RoomReceipt> submitMove({
    required String commandId,
    required String roomId,
    required String matchId,
    required int expectedVersion,
    required int board,
    required int cell,
  }) async {
    commands.add(commandId);
    if (commands.length == 1) throw const RoomFailure('unavailable');
    return const RoomReceipt(roomId: 'room', revision: 6, matchId: 'match', version: 2);
  }

  void emit(int revision, {bool fromCache = false}) {
    rooms.add(
      RoomUpdate(
        fromCache: fromCache,
        snapshot: RoomSnapshot(
          id: 'room',
          revision: revision,
          phase: RoomPhase.playing,
          hostUid: uid,
          guestUid: 'guest',
          turnSeconds: null,
          inviteCode: 'ABCDEFGH',
          createdAtMs: 0,
          rematchVotes: const [],
          match: RoomMatch(
            id: 'match',
            version: 1,
            xUid: uid,
            oUid: 'guest',
            deadlineMs: null,
            outcome: null,
            game: GameState.initial(),
            lastMove: null,
          ),
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
