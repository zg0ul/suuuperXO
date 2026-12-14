import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/match_colors_scope.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/invite_link.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/presentation/room_navigation.dart';
import 'package:suuuperxo/features/rooms/presentation/room_strings.dart';
import 'package:suuuperxo/features/rooms/presentation/widgets/room_message.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

part 'join_room_screen_parts/invitation.dart';

/// Where an invite link or a typed code lands: shows the rules, then takes the seat on one tap.
class JoinRoomScreen extends HookConsumerWidget {
  const JoinRoomScreen({super.key, required this.code});

  /// Straight from a link, so it may be anything.
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final code = inviteCodeFrom(this.code);
    final commandId = useMemoized(newRoomCommandId);
    final joining = useState(false);
    final failure = useState<RoomError?>(null);
    final ownRoomId = useState<String?>(null);

    Future<void> join(String code) async {
      if (joining.value) return;
      joining.value = true;
      failure.value = null;
      try {
        final client = await ref.read(roomClientProvider.future);
        try {
          final receipt = await client.joinRoom(
            commandId: commandId,
            code: code,
            character: ref.read(loadoutProvider)[CosmeticCategory.character]!,
          );
          ref.read(appAnalyticsProvider).roomJoined();
          if (context.mounted) await openRoom(context, client, receipt.roomId);
        } on RoomFailure {
          if (context.mounted) ownRoomId.value = client.activeRoomId;
          rethrow;
        }
      } on Object catch (error) {
        if (context.mounted) failure.value = RoomError.from(error);
      } finally {
        if (context.mounted) joining.value = false;
      }
    }

    void retryPreview(String code) {
      if (ref.read(roomClientProvider).hasError) ref.invalidate(roomClientProvider);
      ref.invalidate(roomPreviewProvider(code));
    }

    // Replaces the link's screen, so Back from the code field goes Home instead of to a dead invite.
    final enterCode = (label: l10n.joinEnterCode, onPressed: () => context.pushReplacement('/play-together'));

    Widget failed(RoomError error, {required VoidCallback onRetry}) {
      // Joining is only forbidden to the room's own host.
      final own = error == RoomError.forbidden && failure.value != null;
      final room = ownRoomId.value;
      return RoomMessage(
        mascot: CharacterState.surprised,
        text: own ? l10n.joinOwnInvite : l10n.roomError(error),
        action: switch (error) {
          RoomError.unavailable || RoomError.unexpected => (label: l10n.roomRetry, onPressed: onRetry),
          _ when own && room != null => (
            label: l10n.joinBackToRoom,
            onPressed: () async {
              final client = await ref.read(roomClientProvider.future);
              if (context.mounted) await openRoom(context, client, room);
            },
          ),
          _ => null,
        },
        secondary: own ? null : enterCode,
      );
    }

    final preview = code == null ? null : ref.watch(roomPreviewProvider(code));
    final blocked =
        code == null ||
        failure.value != null ||
        (preview!.hasError && !preview.isLoading) ||
        (preview.hasValue && !preview.isLoading && preview.requireValue.variant == null);

    final Widget body;
    if (code == null) {
      body = RoomMessage(mascot: CharacterState.surprised, text: l10n.roomInvalidCode, action: enterCode);
    } else if (failure.value case final error?) {
      body = failed(error, onRetry: () => unawaited(join(code)));
    } else {
      body = switch (preview!) {
        AsyncValue(isLoading: true) => RoomMessage(text: l10n.joinChecking),
        AsyncError(:final error) => failed(RoomError.from(error), onRetry: () => retryPreview(code)),
        // The server already refuses rooms this build cannot play; this covers an answer that slipped through.
        AsyncValue(:final value) when value!.variant == null => failed(
          RoomError.unsupportedVariant,
          onRetry: () => retryPreview(code),
        ),
        AsyncValue(:final value) => _Invitation(
          rules: l10n.roomRulesLabel(value!.turnSeconds, variant: value.variant!),
          hostCharacter: value.hostCharacter,
          joining: joining.value,
          onJoin: () => unawaited(join(code)),
        ),
      };
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: blocked ? l10n.joinFailedTitle : l10n.joinTitle,
              subtitle: l10n.playTogether,
              onBack: () => leaveScreen(context),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: body),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
