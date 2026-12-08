import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/shared/widgets/app_btn.dart';
import 'package:suuuperxo/shared/widgets/avatar_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';
import 'package:suuuperxo/shared/widgets/pill_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'setup_screen_parts/player_card.dart';

class SetupScreen extends HookConsumerWidget {
  final SetupParams params;

  const SetupScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = ref.watch(accentColorsProvider);
    final xColor = marks.x;
    final oColor = marks.o;

    final p1Name = useTextEditingController();
    final p2Name = useTextEditingController();
    final p1Avatar = useState(2);
    final p2Avatar = useState(5);
    final difficulty = useState(BotDifficulty.medium);

    void startGame() {
      ref
          .read(gameControllerProvider.notifier)
          .startGame(mode: params.mode, bot: params.vsBot ? difficulty.value : null);
      context.go(
        '/game',
        extra: GameParams(
          p1Name: p1Name.text.trim().isEmpty ? null : p1Name.text,
          p2Name: p2Name.text.trim().isEmpty ? null : p2Name.text,
          p1Avatar: p1Avatar.value,
          p2Avatar: p2Avatar.value,
          mode: params.mode,
          vsBot: params.vsBot,
          difficulty: difficulty.value,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.04),
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.none),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.go('/home'),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary, size: 16),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Text(
                        context.l10n.playerSetup,
                        style: GoogleFonts.spaceGrotesk(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.title,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      PillWidget(
                        label: switch (params.mode) {
                          GameMode.classic => context.l10n.classic,
                          GameMode.speed => context.l10n.speed,
                          GameMode.wild => context.l10n.wild,
                          GameMode.tournament => context.l10n.tournament,
                        },
                        active: true,
                        color: xColor,
                      ),
                    ],
                  ),
                ),

                // Player cards
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.none),
                    children: [
                      _PlayerCard(
                        player: 1,
                        symbol: 'X',
                        color: xColor,
                        controller: p1Name,
                        avatarIdx: p1Avatar.value,
                        onAvatarChange: (i) => p1Avatar.value = i,
                        isBot: false,
                        difficulty: difficulty.value,
                        onDifficultyChange: (_) {},
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      _PlayerCard(
                        player: 2,
                        symbol: 'O',
                        color: oColor,
                        controller: p2Name,
                        avatarIdx: p2Avatar.value,
                        onAvatarChange: (i) => p2Avatar.value = i,
                        isBot: params.vsBot,
                        difficulty: difficulty.value,
                        onDifficultyChange: (d) => difficulty.value = d,
                      ),
                    ],
                  ),
                ),

                // Start button
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s16),
                  child: AppBtn(label: context.l10n.startGame, onTap: startGame),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
