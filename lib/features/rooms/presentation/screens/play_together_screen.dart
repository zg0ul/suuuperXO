import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/app/room_route.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/invite_link.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/presentation/room_navigation.dart';
import 'package:suuuperxo/features/rooms/presentation/room_strings.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'play_together_screen_parts/create_room_card.dart';
part 'play_together_screen_parts/enter_code_card.dart';

/// Create a room or enter an invite. [params] is what Home had selected: it preselects the variant and turn timer.
class PlayTogetherScreen extends HookConsumerWidget {
  const PlayTogetherScreen({super.key, this.params = const PlayTogetherParams()});

  final PlayTogetherParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final variant = useState(params.variant);
    final turnSeconds = useState<int?>(params.timeControl.turnSeconds);
    final busy = useState(false);
    final failure = useState<String?>(null);
    // Kept after a lost reply, so trying again returns the same room instead of creating a second one.
    final attempt = useRef<({GameVariant variant, int? seconds, String id})?>(null);

    Future<void> perform(Future<void> Function(RoomClient client) action) async {
      if (busy.value) return;
      busy.value = true;
      failure.value = null;
      try {
        final client = await ref.read(roomClientProvider.future);
        if (context.mounted) await action(client);
      } on Object catch (error, stackTrace) {
        if (kDebugMode) {
          debugPrintStack(
            label: error is RoomFailure ? error.code : error.runtimeType.toString(),
            stackTrace: stackTrace,
          );
        }
        if (!context.mounted) return;
        if (ref.read(roomClientProvider).hasError) ref.invalidate(roomClientProvider);
        final reason = RoomError.from(error);
        if (reason != RoomError.unavailable) attempt.value = null;
        failure.value = l10n.roomError(reason);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Future<void> create(RoomClient client) async {
      final seconds = turnSeconds.value;
      final rules = variant.value;
      final existing = attempt.value;
      final id = existing != null && existing.seconds == seconds && existing.variant == rules
          ? existing.id
          : newRoomCommandId();
      attempt.value = (variant: rules, seconds: seconds, id: id);
      final receipt = await client.createRoom(
        commandId: id,
        turnSeconds: seconds,
        character: ref.read(loadoutProvider)[CosmeticCategory.character]!,
        variant: rules,
      );
      attempt.value = null;
      ref
          .read(appAnalyticsProvider)
          .roomCreated(variant: rules.wire, timeControl: TimeControl.fromTurnSeconds(seconds).wire);
      if (context.mounted) await openRoom(context, client, receipt.roomId);
    }

    Future<void> resume(RoomClient client) async {
      final roomId = client.activeRoomId;
      if (roomId == null) {
        failure.value = l10n.noRoomToResume;
      } else {
        await openRoom(context, client, roomId);
      }
    }

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: l10n.friendOnline,
              subtitle: l10n.playFriendSubtitle,
              onBack: () => leaveScreen(context),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s16,
                      AppSpacing.s16,
                      AppSpacing.s16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      _CreateRoomCard(
                        variant: variant.value,
                        onVariantChange: busy.value ? null : (choice) => variant.value = choice,
                        turnSeconds: turnSeconds.value,
                        onTurnSecondsChange: busy.value ? null : (seconds) => turnSeconds.value = seconds,
                        onCreate: busy.value ? null : () => unawaited(perform(create)),
                        busy: busy.value,
                      ),
                      if (failure.value case final message?)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s16),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              message,
                              textAlign: TextAlign.center,
                              style: AppTypography.style(
                                AppTypography.bodyLarge,
                                weight: FontWeight.w600,
                                color: AppTheme.pink,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.s16),
                      const _EnterCodeCard(),
                      const SizedBox(height: AppSpacing.s16),
                      StickerButton(
                        label: l10n.resumeRoom,
                        onPressed: busy.value ? null : () => unawaited(perform(resume)),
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
      ),
    );
  }
}
