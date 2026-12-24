import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/side_mark.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'setup_screen_parts/player_card.dart';

/// Names (and the bot's difficulty) before a local match. Each side shows the character it will play as.
class SetupScreen extends HookConsumerWidget {
  final SetupParams params;

  const SetupScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final myCharacter = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final p1Name = useTextEditingController();
    final p2Name = useTextEditingController();
    final difficulty = useState(BotDifficulty.medium);

    void startGame() {
      ref
          .read(gameControllerProvider.notifier)
          .startGame(
            variant: params.variant,
            timeControl: params.timeControl,
            bot: params.vsBot ? difficulty.value : null,
          );
      // Replaces setup, so leaving the match goes back to where the player started.
      context.pushReplacement(
        '/game',
        extra: GameParams(
          p1Name: p1Name.text.trim().isEmpty ? null : p1Name.text.trim(),
          p2Name: p2Name.text.trim().isEmpty ? null : p2Name.text.trim(),
          variant: params.variant,
          timeControl: params.timeControl,
          vsBot: params.vsBot,
          difficulty: difficulty.value,
        ),
      );
    }

    final modeLabel = matchSetupLabel(l10n, params.variant, params.timeControl);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: l10n.playerSetup, subtitle: modeLabel, onBack: () => leaveScreen(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s16),
                children: [
                  _PlayerCard(
                    side: Player.playerOne,
                    characterId: myCharacter,
                    controller: p1Name,
                    hint: params.vsBot ? l10n.you : l10n.playerNumber(1),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  _PlayerCard(
                    side: Player.playerTwo,
                    characterId: opponentCharacterFor(myCharacter),
                    controller: p2Name,
                    hint: params.vsBot ? l10n.bot : l10n.playerNumber(2),
                    difficulty: params.vsBot ? difficulty.value : null,
                    onDifficultyChange: (d) => difficulty.value = d,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s16),
              child: StickerButton(label: l10n.startGame, onPressed: startGame),
            ),
          ],
        ),
      ),
    );
  }
}
