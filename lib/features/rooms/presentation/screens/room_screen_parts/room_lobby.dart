part of '../room_screen.dart';

class _RoomLobby extends ConsumerWidget {
  const _RoomLobby({
    required this.room,
    required this.uid,
    required this.state,
    required this.controller,
    required this.onLeave,
  });

  final RoomSnapshot room;
  final String uid;
  final RoomViewState state;
  final RoomController controller;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final isHost = uid == room.hostUid;
    final full = room.guestUid != null;
    final canAct = state.canAct;

    return SafeArea(
      child: Column(
        children: [
          ScreenHeader(
            title: isHost ? (full ? l10n.roomGuestReady : l10n.lobbyTitle) : l10n.roomWaitingForHost,
            subtitle: l10n.roomRulesLabel(room.turnSeconds),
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
                            characterId: isHost ? mine : opponentCharacterFor(mine),
                            side: Player.playerOne,
                            taken: true,
                          ),
                        ),
                        Expanded(
                          child: _SeatCard(
                            name: isHost ? l10n.friend : l10n.you,
                            characterId: isHost ? opponentCharacterFor(mine) : mine,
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
