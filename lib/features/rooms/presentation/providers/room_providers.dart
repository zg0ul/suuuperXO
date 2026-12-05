import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';

final roomClientProvider = FutureProvider<RoomClient>((ref) => FirebaseRoomClient.connect());

final onlineRoomProvider = NotifierProvider.autoDispose.family<RoomController, RoomViewState, String>(
  RoomController.new,
);
