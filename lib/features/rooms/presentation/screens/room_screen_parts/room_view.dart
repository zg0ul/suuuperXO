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
    // The letter in the last match seen, to point out when a rematch swaps it.
    final seat = useRef<({String? matchId, Player? side, bool changed})>((matchId: null, side: null, changed: false));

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
      if (error == RoomError.closed) {
        return RoomMessage(mascot: CharacterState.surprised, text: l10n.roomClosed, action: home);
      }
      return RoomMessage(
        mascot: error == null ? CharacterState.thinking : CharacterState.surprised,
        text: error == null ? l10n.roomCheckingConnection : l10n.roomError(error),
        action: error == null ? null : (label: l10n.roomReconnect, onPressed: controller.reconnect),
        secondary: home,
      );
    }

    // A newer app made this room with rules this build does not have. Its board is never read, let alone played as
    // Classic: the player is told to update, and may still leave a room that is not mid-match.
    final variant = room.variant;
    if (variant == null) {
      if (room.phase == RoomPhase.closed) {
        return RoomMessage(mascot: CharacterState.surprised, text: l10n.roomClosed, action: home);
      }
      final canLeave = room.phase != RoomPhase.playing && state.canAct;
      return RoomMessage(
        mascot: CharacterState.surprised,
        text: l10n.roomUnsupportedVariant,
        action: home,
        secondary: canLeave ? (label: l10n.roomLeave, onPressed: leave) : null,
      );
    }

    // The room remembers the mascot each player brought, so both phones keep showing the same pair.
    final String mine =
        characterById(room.characterOf(uid))?.id ??
        ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final theirs = friendCharacter(room.friendCharacterOf(uid), mine: mine);
    Widget dressed(Player mySide, Widget child) =>
        MatchColorsScope(mine: mine, theirs: theirs, mySide: mySide, child: child);

    final match = room.match;
    // A finished match stays readable after the friend leaves; only a room without one shows "closed".
    if (match != null && (room.phase != RoomPhase.closed || match.outcome != null)) {
      final side = match.playerFor(uid);
      if (seat.value.matchId != match.id) {
        seat.value = (matchId: match.id, side: side, changed: seat.value.side != null && seat.value.side != side);
      }
      // Keyed by match, so a rematch starts with a fresh board and no result on top.
      return dressed(
        side,
        _RoomMatchView(
          key: ValueKey(match.id),
          room: room,
          variant: variant,
          match: match,
          uid: uid,
          mine: mine,
          theirs: theirs,
          state: state,
          markChanged: seat.value.changed,
          controller: controller,
          onLeave: leave,
        ),
      );
    }
    if (room.phase == RoomPhase.closed) {
      return RoomMessage(mascot: CharacterState.surprised, text: l10n.roomClosed, action: home);
    }
    // The host opens as X.
    return dressed(
      uid == room.hostUid ? Player.playerOne : Player.playerTwo,
      _RoomLobby(
        room: room,
        variant: variant,
        uid: uid,
        mine: mine,
        theirs: theirs,
        state: state,
        controller: controller,
        onLeave: leave,
      ),
    );
  }
}
