import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/rooms/application/online_data_deletion.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';

import 'fake_room_client.dart';

void main() {
  test('a phone that never played online deletes nothing and never connects', () async {
    var connected = false;
    final container = ProviderContainer(
      overrides: [
        onlineSessionExistsProvider.overrideWithValue(() async => false),
        roomClientProvider.overrideWith((ref) async {
          connected = true;
          return FakeRoomClient();
        }),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(deleteOnlineDataProvider)(), OnlineDataDeletion.nothingStored);
    expect(connected, isFalse);
  });

  test('a player who played online is deleted on the server and starts over as a new guest', () async {
    final clients = <FakeRoomClient>[];
    final container = ProviderContainer(
      overrides: [
        onlineSessionExistsProvider.overrideWithValue(() async => true),
        roomClientProvider.overrideWith((ref) async => (clients..add(FakeRoomClient())).last),
      ],
    );
    addTearDown(container.dispose);
    await container.read(roomClientProvider.future);

    expect(await container.read(deleteOnlineDataProvider)(), OnlineDataDeletion.deleted);
    expect(clients.first.calls, ['delete']);
    await container.read(roomClientProvider.future);
    expect(clients, hasLength(2), reason: 'the next online game connects afresh');
  });

  test('a failed earlier connection is retried, and a failure to delete is reported', () async {
    var attempts = 0;
    final container = ProviderContainer(
      overrides: [
        onlineSessionExistsProvider.overrideWithValue(() async => true),
        roomClientProvider.overrideWith((ref) async {
          attempts++;
          throw const RoomFailure('network-request-failed');
        }),
      ],
    );
    addTearDown(container.dispose);
    await expectLater(container.read(roomClientProvider.future), throwsA(isA<RoomFailure>()));

    await expectLater(container.read(deleteOnlineDataProvider)(), throwsA(isA<RoomFailure>()));
    expect(attempts, 2);
  });
}
