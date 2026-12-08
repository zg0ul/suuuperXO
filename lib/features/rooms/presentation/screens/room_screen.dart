import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/rooms/presentation/providers/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/room_strings.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class RoomScreen extends HookConsumerWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final client = ref.watch(roomClientProvider);
    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () {
          if (ref.read(roomClientProvider).hasValue) ref.read(onlineRoomProvider(roomId).notifier).reconnect();
        },
      );
      return listener.dispose;
    }, [roomId]);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privateRoom)),
      body: SafeArea(
        child: client.when(
          data: (client) => _buildRoom(context, ref, client),
          loading: () => Center(child: Text(l10n.roomCheckingConnection)),
          error: (error, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(roomClientProvider),
              child: Text(l10n.roomError(RoomError.from(error))),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoom(BuildContext context, WidgetRef ref, RoomClient client) {
    final l10n = context.l10n;
    final state = ref.watch(onlineRoomProvider(roomId));
    final controller = ref.read(onlineRoomProvider(roomId).notifier);
    final room = state.snapshot;
    if (room == null) {
      final error = state.error;
      return Center(
        child: error == null
            ? Text(l10n.roomCheckingConnection)
            : TextButton(onPressed: controller.reconnect, child: Text(l10n.roomError(error))),
      );
    }
    if (room.phase == RoomPhase.closed) {
      return Center(child: Text(l10n.roomClosed));
    }

    final canAct = state.fresh && !state.busy && !state.canRetry;
    final match = room.match;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!state.fresh) Text(l10n.roomReconnecting, textAlign: TextAlign.center),
              if (state.busy) const LinearProgressIndicator(),
              if (state.error case final error?)
                Semantics(liveRegion: true, child: Text(l10n.roomError(error), textAlign: TextAlign.center)),
              if (state.canRetry)
                TextButton(onPressed: controller.retry, child: Text(l10n.roomRetry))
              else if (!state.fresh)
                TextButton(onPressed: controller.reconnect, child: Text(l10n.roomReconnect)),
              if (room.phase == RoomPhase.waiting)
                Expanded(child: _lobby(context, room, client.uid, controller, canAct))
              else if (match != null) ...[
                if (room.phase == RoomPhase.playing) _turn(context, match, client.uid, state),
                // Keyed so the board keeps its state (animations, haptics) when the turn
                // line and result controls around it appear or disappear.
                Expanded(
                  key: ValueKey('board-${match.id}'),
                  child: Center(
                    child: MetaBoardWidget(
                      game: match.game,
                      lastMove: match.lastMove,
                      onMove: state.canMove ? (board, cell) => unawaited(controller.move(board, cell)) : null,
                    ),
                  ),
                ),
                if (room.phase == RoomPhase.finished)
                  _result(
                    context,
                    room,
                    match,
                    client.uid,
                    controller,
                    canAct,
                    ref.read(interstitialControllerProvider),
                  )
                else
                  TextButton(
                    onPressed: canAct ? () => unawaited(_confirmResign(context, controller)) : null,
                    child: Text(l10n.roomResign),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _lobby(BuildContext context, RoomSnapshot room, String uid, RoomController controller, bool canAct) {
    final l10n = context.l10n;
    final isHost = uid == room.hostUid;
    return ListView(
      children: [
        Text(l10n.roomRulesLabel(room.turnSeconds), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.s24),
        Text(l10n.roomCode, textAlign: TextAlign.center),
        SelectableText(
          room.inviteCode,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: AppTypography.headlineLarge, fontWeight: FontWeight.bold),
        ),
        TextButton(onPressed: () => unawaited(_copyCode(context, room.inviteCode)), child: Text(l10n.copyRoomCode)),
        const SizedBox(height: AppSpacing.s24),
        Text(
          isHost ? (room.guestUid == null ? l10n.roomWaiting : l10n.roomGuestReady) : l10n.roomWaitingForHost,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.s12),
        if (isHost)
          FilledButton(
            onPressed: canAct && room.guestUid != null ? controller.start : null,
            child: Text(l10n.roomStart),
          ),
        TextButton(onPressed: canAct ? controller.leave : null, child: Text(l10n.roomLeave)),
      ],
    );
  }

  Widget _turn(BuildContext context, RoomMatch match, String uid, RoomViewState state) {
    final l10n = context.l10n;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            state.busy
                ? l10n.roomSending
                : match.playerFor(uid) == match.game.currentPlayer
                ? l10n.roomTurnYou
                : l10n.roomTurnOpponent,
            textAlign: TextAlign.center,
          ),
        ),
        if (state.remainingSeconds case final seconds?) Text(l10n.roomSeconds(seconds)),
      ],
    );
  }

  Widget _result(
    BuildContext context,
    RoomSnapshot room,
    RoomMatch match,
    String uid,
    RoomController controller,
    bool canAct,
    InterstitialController ads,
  ) {
    final l10n = context.l10n;
    final outcome = match.outcome;
    final summary = switch (outcome?.reason) {
      MatchEndReason.expired => l10n.roomExpiredMatch,
      MatchEndReason.draw => l10n.matchDraw,
      _ =>
        match.game.result == GameResult.tied
            ? l10n.matchDraw
            : outcome?.winner == match.playerFor(uid)
            ? l10n.roomYouWon
            : l10n.roomFriendWon,
    };
    final voted = room.rematchVotes.contains(uid);
    return Column(
      children: [
        Text(summary, style: const TextStyle(fontSize: AppTypography.title)),
        if (outcome?.reason == MatchEndReason.timeout) Text(l10n.roomTimeout),
        if (outcome?.reason == MatchEndReason.resign) Text(l10n.roomResigned),
        if (voted) Text(l10n.roomRematchWaiting),
        if (!voted && room.rematchVotes.isNotEmpty) Text(l10n.roomFriendWantsRematch),
        if (room.rematchDeclinedBy != null) Text(l10n.roomRematchDeclined),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.s8,
          children: [
            FilledButton(
              // An allowed interstitial plays before the vote, so a rematch's turn clock never starts under it.
              onPressed: canAct && !voted
                  ? () async {
                      await ads.maybeShowAtBreak();
                      await controller.voteRematch(accept: true);
                    }
                  : null,
              child: Text(l10n.roomRematch),
            ),
            if (room.rematchVotes.isNotEmpty)
              TextButton(
                onPressed: canAct ? () => unawaited(controller.voteRematch(accept: false)) : null,
                child: Text(l10n.roomDeclineRematch),
              ),
            TextButton(onPressed: canAct ? controller.leave : null, child: Text(l10n.roomLeave)),
          ],
        ),
      ],
    );
  }

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.roomCodeCopied)));
  }

  Future<void> _confirmResign(BuildContext context, RoomController controller) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.roomConfirmResign),
        content: Text(l10n.roomResignMessage),
        actions: [
          TextButton(onPressed: () => dialogContext.pop(false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => dialogContext.pop(true), child: Text(l10n.roomResign)),
        ],
      ),
    );
    if (context.mounted && confirmed == true) await controller.resign();
  }
}
