import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';

enum OnlineDataDeletion { nothingStored, deleted }

/// Whether this phone has played online. Reads local preferences only, so asking never signs in.
final onlineSessionExistsProvider = Provider<Future<bool> Function()>((ref) => FirebaseRoomClient.hasSession);

/// Deletes this player's online data on the server and forgets the session here. A phone that never played
/// online has nothing on the server, so it answers [OnlineDataDeletion.nothingStored] without connecting.
final deleteOnlineDataProvider = Provider<Future<OnlineDataDeletion> Function()>(
  (ref) => () async {
    if (!await ref.read(onlineSessionExistsProvider)()) return OnlineDataDeletion.nothingStored;
    // A failed connection is remembered (see roomClientProvider); this is a fresh attempt.
    if (ref.read(roomClientProvider).hasError) ref.invalidate(roomClientProvider);
    final client = await ref.read(roomClientProvider.future);
    await client.deleteOnlineData();
    ref.invalidate(roomClientProvider);
    return OnlineDataDeletion.deleted;
  },
);
