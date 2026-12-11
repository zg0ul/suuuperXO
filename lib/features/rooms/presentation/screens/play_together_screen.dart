import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/presentation/providers/room_providers.dart';
import 'package:suuuperxo/features/rooms/presentation/room_strings.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class PlayTogetherScreen extends HookConsumerWidget {
  const PlayTogetherScreen({super.key, this.localMode = GameMode.classic});

  final GameMode localMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final code = useTextEditingController();
    useListenable(code);
    final turnSeconds = useState(0);
    final busy = useState(false);
    final confirming = useState(false);
    final failure = useState<String?>(null);
    final hostAttempt = useRef<({int seconds, String id})?>(null);
    final joinAttempt = useRef<({String code, String id})?>(null);

    Future<void> openRoom(RoomClient client, String roomId) async {
      try {
        await client.saveActiveRoom(roomId);
      } on Exception {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.roomResumeUnavailable)));
      }
      if (!context.mounted) return;
      unawaited(context.pushNamed<void>(RoomRoute.name, pathParameters: {RoomRoute.roomId: roomId}));
    }

    Future<void> perform(Future<void> Function(RoomClient client) action) async {
      if (busy.value) return;
      busy.value = true;
      failure.value = null;
      try {
        final client = await ref.read(roomClientProvider.future);
        if (context.mounted) await action(client);
      } catch (error, stackTrace) {
        if (kDebugMode) {
          debugPrintStack(
            label: error is RoomFailure ? error.code : error.runtimeType.toString(),
            stackTrace: stackTrace,
          );
        }
        if (context.mounted) {
          if (ref.read(roomClientProvider).hasError) ref.invalidate(roomClientProvider);
          final reason = RoomError.from(error);
          if (reason != RoomError.unavailable) {
            hostAttempt.value = null;
            joinAttempt.value = null;
          }
          failure.value = l10n.roomError(reason);
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> host(RoomClient client) async {
      final seconds = turnSeconds.value;
      final existing = hostAttempt.value;
      final commandId = existing?.seconds == seconds ? existing!.id : newRoomCommandId();
      hostAttempt.value = (seconds: seconds, id: commandId);
      final receipt = await client.createRoom(commandId: commandId, turnSeconds: seconds == 0 ? null : seconds);
      if (!context.mounted) return;
      hostAttempt.value = null;
      await openRoom(client, receipt.roomId);
    }

    Future<void> join(RoomClient client) async {
      final inviteCode = code.text.trim().toUpperCase();
      final existing = joinAttempt.value;
      if (existing?.code != inviteCode) {
        final seconds = await client.previewRoom(inviteCode);
        if (!context.mounted) return;
        confirming.value = true;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.joinRoom),
            content: Text(l10n.roomRulesLabel(seconds)),
            actions: [
              TextButton(onPressed: () => dialogContext.pop(false), child: Text(l10n.cancel)),
              FilledButton(onPressed: () => dialogContext.pop(true), child: Text(l10n.joinRoom)),
            ],
          ),
        );
        if (!context.mounted) return;
        confirming.value = false;
        if (confirmed != true) return;
      }
      final commandId = existing?.code == inviteCode ? existing!.id : newRoomCommandId();
      joinAttempt.value = (code: inviteCode, id: commandId);
      final receipt = await client.joinRoom(commandId: commandId, code: inviteCode);
      if (!context.mounted) return;
      joinAttempt.value = null;
      await openRoom(client, receipt.roomId);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.playTogether)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s20),
              children: [
                DropdownButtonFormField<int>(
                  initialValue: turnSeconds.value,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.roomRules),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(l10n.roomUntimed)),
                    for (final seconds in const [15, 30, 60])
                      DropdownMenuItem(
                        value: seconds,
                        child: Text(l10n.roomTimed(seconds), overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: busy.value ? null : (value) => turnSeconds.value = value ?? 0,
                ),
                const SizedBox(height: AppSpacing.s12),
                FilledButton(onPressed: busy.value ? null : () => unawaited(perform(host)), child: Text(l10n.hostRoom)),
                const SizedBox(height: AppSpacing.s24),
                TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(labelText: l10n.roomCode),
                  enabled: !busy.value,
                ),
                const SizedBox(height: AppSpacing.s12),
                OutlinedButton(
                  onPressed: busy.value || code.text.trim().isEmpty ? null : () => unawaited(perform(join)),
                  child: Text(l10n.joinRoom),
                ),
                TextButton(
                  onPressed: busy.value
                      ? null
                      : () => unawaited(
                          perform((client) async {
                            final roomId = client.activeRoomId;
                            if (roomId == null) {
                              failure.value = l10n.noRoomToResume;
                            } else {
                              await openRoom(client, roomId);
                            }
                          }),
                        ),
                  child: Text(l10n.resumeRoom),
                ),
                if (busy.value && !confirming.value) const LinearProgressIndicator(),
                if (failure.value case final message?)
                  Semantics(
                    liveRegion: true,
                    child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                const SizedBox(height: AppSpacing.s12),
                TextButton(
                  onPressed: busy.value ? null : () => context.go('/setup', extra: SetupParams(mode: localMode)),
                  child: Text(l10n.sameDevice),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
