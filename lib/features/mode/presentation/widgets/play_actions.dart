import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/play_selection.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/action_tile.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

/// Play vs Bot, Friend online and Two players, each starting the mode and clock in [playSelectionProvider].
class PlayActions extends ConsumerWidget {
  const PlayActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pick = ref.watch(playSelectionProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StickerButton(
          label: l10n.playVsBot,
          onPressed: () => unawaited(
            context.push<void>(
              '/setup',
              extra: SetupParams(variant: pick.variant, timeControl: pick.timeControl, vsBot: true),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            Expanded(
              child: ActionTile(
                icon: Icons.link_rounded,
                label: l10n.friendOnline,
                hint: l10n.friendOnlineHint,
                color: AppTheme.pink,
                onTap: () => unawaited(
                  context.push<void>(
                    '/play-together',
                    extra: PlayTogetherParams(variant: pick.variant, timeControl: pick.timeControl),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s14),
            Expanded(
              child: ActionTile(
                icon: Icons.phone_android_rounded,
                label: l10n.twoPlayers,
                hint: l10n.twoPlayersHint,
                color: AppTheme.periwinkle,
                onTap: () => unawaited(
                  context.push<void>(
                    '/setup',
                    extra: SetupParams(variant: pick.variant, timeControl: pick.timeControl),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
