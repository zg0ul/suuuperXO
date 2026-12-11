import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';

/// Never retried automatically: Riverpod would keep the future pending for about 40 seconds, which looks like a
/// hang. Screens show the error at once and offer Retry.
final roomClientProvider = FutureProvider<RoomClient>((ref) => FirebaseRoomClient.connect(), retry: (_, _) => null);

final onlineRoomProvider = NotifierProvider.autoDispose.family<RoomController, RoomViewState, String>(
  RoomController.new,
);

/// The rules and the host's mascot behind an invite code.
///
/// Never retried automatically: the server rate-limits lookups, and an invalid code stays invalid.
final roomPreviewProvider = FutureProvider.autoDispose.family<RoomPreview, String>(
  (ref, code) async => (await ref.watch(roomClientProvider.future)).previewRoom(code),
  retry: (_, _) => null,
);
