import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Remembers the room for "Resume Room", then replaces the current screen with it. A seat that could not be
/// remembered still opens: the player only loses the shortcut back.
Future<void> openRoom(BuildContext context, RoomClient client, String roomId) async {
  try {
    await client.saveActiveRoom(roomId);
  } on Exception {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.roomResumeUnavailable)));
  }
  if (!context.mounted) return;
  context.pushReplacementNamed(RoomRoute.name, pathParameters: {RoomRoute.roomId: roomId});
}

/// Back to whatever opened this screen, or Home when an invite link did.
void leaveScreen(BuildContext context) => context.canPop() ? context.pop() : context.go('/home');
