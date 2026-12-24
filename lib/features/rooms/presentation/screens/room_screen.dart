import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/match_colors_scope.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/side_mark.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match_recap.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/coach_copy.dart';
import 'package:suuuperxo/features/game/presentation/match_result_copy.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/features/game/presentation/widgets/free_move_bubble.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_surface.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/player_indicator.dart';
import 'package:suuuperxo/features/game/presentation/widgets/speed_timer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/reward_summary_view.dart';
import 'package:suuuperxo/features/rooms/application/invite_sharing.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/rooms/presentation/room_strings.dart';
import 'package:suuuperxo/features/rooms/presentation/widgets/room_message.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'room_screen_parts/connection_strip.dart';
part 'room_screen_parts/invite_card.dart';
part 'room_screen_parts/room_lobby.dart';
part 'room_screen_parts/room_match_view.dart';
part 'room_screen_parts/room_menu.dart';
part 'room_screen_parts/room_result.dart';
part 'room_screen_parts/room_view.dart';
part 'room_screen_parts/seat_card.dart';

/// An online room: lobby, match and result, all drawn from the server's latest snapshot.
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

    final home = (label: l10n.backToHome, onPressed: () => context.go('/home'));
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: client.when(
        data: (client) => _RoomView(roomId: roomId, uid: client.uid),
        loading: () => RoomMessage(text: l10n.roomCheckingConnection, secondary: home),
        error: (error, _) => RoomMessage(
          mascot: CharacterState.surprised,
          text: l10n.roomError(RoomError.from(error)),
          action: (label: l10n.roomRetry, onPressed: () => ref.invalidate(roomClientProvider)),
          secondary: home,
        ),
      ),
    );
  }
}
