import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

/// One mascot on the results screen.
typedef ResultMascot = ({String characterId, CharacterState state, Player side, double size});

/// Full-screen result: a big headline, a factual stats line, the two mascots and the two ways out.
///
/// A win plays the equipped celebration, confetti unless the player chose another; a loss or draw stays quiet. [jingle] plays once when the screen appears. The background is always the dark canvas, never a bright fill:
/// a mascot's body colour must stay visible whichever character is equipped.
class MatchResultView extends HookConsumerWidget {
  const MatchResultView({
    super.key,
    required this.celebrate,
    required this.headline,
    required this.subline,
    required this.left,
    required this.right,
    required this.onPlayAgain,
    required this.onMenu,
    this.bubble,
    this.playAgainLabel,
    this.menuLabel,
    this.jingle,
    this.rewards,
  });

  static const background = AppTheme.canvas;

  /// Win look: the equipped victory celebration (confetti by default) behind the mascots.
  final bool celebrate;
  final String headline;
  final String subline;
  final ResultMascot left;
  final ResultMascot right;

  /// A mascot line under the characters (loss and draw).
  final String? bubble;

  /// Null disables the button, for example while an online friend decides.
  final VoidCallback? onPlayAgain;
  final VoidCallback? onMenu;

  /// Override the default "Play Again" and "Menu" labels.
  final String? playAgainLabel;
  final String? menuLabel;

  /// [SoundEffect.win], [SoundEffect.lose] or [SoundEffect.draw], for whoever is holding the phone.
  final SoundEffect? jingle;

  /// What the match paid (a `RewardSummaryView`), above the buttons. It grows in when the reward is known; the
  /// mascots shrink to make room, so the buttons never move off screen or wait for it.
  final Widget? rewards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (jingle case final sound?) ref.read(soundsProvider).play(sound);
      return null;
    }, const []);

    Widget pop(Widget child, {int delay = 0}) => reduceMotion
        ? child
        : child
              .animate(delay: delay.ms)
              .fadeIn(duration: 250.ms)
              .scale(begin: const Offset(0.85, 0.85), duration: 350.ms, curve: Curves.easeOutBack);

    return Container(
      color: background,
      child: Stack(
        children: [
          if (celebrate) Positioned.fill(child: VictoryCelebration(celebrationId: ref.watch(equippedVictoryProvider))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s32, AppSpacing.s24, AppSpacing.s24),
              child: Column(
                children: [
                  pop(
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        headline,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: AppTypography.style(AppTypography.display, weight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    subline,
                    textAlign: TextAlign.center,
                    style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w500, color: AppTheme.muted),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: pop(
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                spacing: AppSpacing.s16,
                                children: [
                                  for (final m in [left, right])
                                    CharacterView(
                                      characterId: m.characterId,
                                      state: m.state,
                                      size: m.size,
                                      side: m.side,
                                    ),
                                ],
                              ),
                              if (bubble case final text?) ...[
                                const SizedBox(height: AppSpacing.s16),
                                SpeechBubble(text: text),
                              ],
                            ],
                          ),
                          delay: 120,
                        ),
                      ),
                    ),
                  ),
                  if (rewards case final summary?)
                    AnimatedSize(
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: summary,
                      ),
                    ),
                  StickerButton(label: playAgainLabel ?? l10n.playAgain, onPressed: onPlayAgain),
                  const SizedBox(height: AppSpacing.s8),
                  StickerButton(
                    label: menuLabel ?? l10n.menu,
                    onPressed: onMenu,
                    variant: StickerVariant.secondary,
                    size: StickerSize.medium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
