part of '../room_screen.dart';

class _RoomLobby extends StatelessWidget {
  const _RoomLobby({
    required this.room,
    required this.variant,
    required this.uid,
    required this.mine,
    required this.theirs,
    required this.state,
    required this.controller,
    required this.onLeave,
  });

  final RoomSnapshot room;

  /// The room's rules, known to this build.
  final GameVariant variant;
  final String uid;

  /// The two mascots, as this phone shows them.
  final String mine;
  final String theirs;
  final RoomViewState state;
  final RoomController controller;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isHost = uid == room.hostUid;
    final full = room.guestUid != null;
    final canAct = state.canAct;

    return SafeArea(
      child: Column(
        children: [
          ScreenHeader(
            title: isHost ? (full ? l10n.roomGuestReady : l10n.lobbyTitle) : l10n.roomWaitingForHost,
            subtitle: l10n.roomRulesLabel(room.turnSeconds, variant: variant),
            onBack: () => leaveScreen(context),
          ),
          _ConnectionStrip(
            state: state,
            controller: controller,
            idle: SpeechBubble(text: l10n.lobbyTip),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  children: [
                    Row(
                      spacing: AppSpacing.s12,
                      children: [
                        // The host opens as X, so that seat comes first for both players.
                        Expanded(
                          child: _SeatCard(
                            name: isHost ? l10n.you : l10n.friend,
                            characterId: isHost ? mine : theirs,
                            side: Player.playerOne,
                            taken: true,
                          ),
                        ),
                        Expanded(
                          child: _SeatCard(
                            name: isHost ? l10n.friend : l10n.you,
                            characterId: isHost ? theirs : mine,
                            side: Player.playerTwo,
                            taken: full,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s20),
                    if (isHost && full)
                      StickerButton(
                        label: l10n.roomStart,
                        onPressed: canAct ? () => unawaited(controller.start()) : null,
                      )
                    else if (isHost)
                      _InviteCard(code: room.inviteCode),
                    const SizedBox(height: AppSpacing.s16),
                    StickerButton(
                      label: l10n.roomLeave,
                      onPressed: canAct ? onLeave : null,
                      variant: StickerVariant.secondary,
                      size: StickerSize.medium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
