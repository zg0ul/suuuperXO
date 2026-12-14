import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/app/leave_screen.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/board_pointer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/screen_header.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

part 'how_to_play_screen_parts/rule_card.dart';
part 'how_to_play_screen_parts/rule_diagram.dart';
part 'how_to_play_screen_parts/rule_positions.dart';

/// The rules in four short cards, each with a still board, and a way back into the coached game.
/// Opened from Home and Settings, so a player who skipped or forgot the first game can learn again.
class HowToPlayScreen extends ConsumerWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final myCharacter = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final rival = characterById(opponentCharacterFor(myCharacter))?.name(l10n) ?? l10n.bot;

    final rules = [
      (l10n.rule1Title, l10n.rule1Body, _RulePosition.smallWin),
      (l10n.rule2Title, l10n.rule2Body, _RulePosition.sent),
      (l10n.rule3Title, l10n.rule3Body, _RulePosition.free),
      (l10n.rule4Title, l10n.rule4Body, _RulePosition.bigWin),
    ];

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: l10n.howToPlay, subtitle: l10n.howToPlaySubtitle, onBack: () => leaveScreen(context)),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s16),
                itemCount: rules.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
                itemBuilder: (context, i) {
                  final (title, body, position) = rules[i];
                  return _RuleCard(
                    number: i + 1,
                    title: title,
                    body: body,
                    diagram: _RuleDiagram(position: position),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s16),
              child: StickerButton(
                label: l10n.howToPlayPractice(rival),
                onPressed: () => unawaited(context.push<void>(HowToPlayRoute.practice)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
