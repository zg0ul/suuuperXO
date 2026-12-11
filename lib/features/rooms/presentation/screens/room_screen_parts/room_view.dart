part of '../room_screen.dart';

/// Picks the view for the room's phase and owns leaving it.
class _RoomView extends HookConsumerWidget {
  const _RoomView({required this.roomId, required this.uid});

  final String roomId;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(onlineRoomProvider(roomId));
    final controller = ref.read(onlineRoomProvider(roomId).notifier);
    final leaving = useRef(false);

    // Waits for the server to confirm, so the room is also cleared from "Resume Room" before this screen goes.
    ref.listen(onlineRoomProvider(roomId), (_, next) {
      if (leaving.value && next.snapshot?.phase == RoomPhase.closed) context.go('/home');
    });
    void leave() {
      leaving.value = true;
      unawaited(controller.leave());
    }

    final home = (label: l10n.backToHome, onPressed: () => context.go('/home'));
    final room = state.snapshot;
    if (room == null) {
      final error = state.error;
      return RoomMessage(
        mascot: error == null ? CharacterState.thinking : CharacterState.surprised,
        text: error == null ? l10n.roomCheckingConnection : l10n.roomError(error),
        action: error == null ? null : (label: l10n.roomReconnect, onPressed: controller.reconnect),
        secondary: home,
      );
    }

    final match = room.match;
    // A finished match stays readable after the friend leaves; only a room without one shows "closed".
    if (match != null && (room.phase != RoomPhase.closed || match.outcome != null)) {
      // Keyed by match, so a rematch starts with a fresh board and no result on top.
      return _RoomMatchView(
        key: ValueKey(match.id),
        room: room,
        match: match,
        uid: uid,
        state: state,
        controller: controller,
        onLeave: leave,
      );
    }
    if (room.phase == RoomPhase.closed) {
      return RoomMessage(mascot: CharacterState.surprised, text: l10n.roomClosed, action: home);
    }
    return _RoomLobby(room: room, uid: uid, state: state, controller: controller, onLeave: leave);
  }
}
