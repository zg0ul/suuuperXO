import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';

final roomClientProvider = FutureProvider<RoomClient>((ref) => FirebaseRoomClient.connect());

final onlineRoomProvider = NotifierProvider.autoDispose.family<RoomController, RoomViewState, String>(
  RoomController.new,
);

/// The turn limit of the room behind an invite code; null means untimed.
///
/// Never retried automatically: the server rate-limits lookups, and an invalid code stays invalid.
final roomPreviewProvider = FutureProvider.autoDispose.family<int?, String>(
  (ref, code) async => (await ref.watch(roomClientProvider.future)).previewRoom(code),
  retry: (_, _) => null,
);
