import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match_recap.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/coach_copy.dart';
import 'package:suuuperxo/features/game/presentation/match_result_copy.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/undo_window.dart';
import 'package:suuuperxo/features/game/presentation/widgets/free_move_bubble.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_surface.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/player_indicator.dart';
import 'package:suuuperxo/features/game/presentation/widgets/reset_rush_rules_card.dart';
import 'package:suuuperxo/features/game/presentation/widgets/speed_timer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/reward_summary_view.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'game_screen_parts/menu_modal.dart';
part 'game_screen_parts/rules_modal.dart';

String _playerName(BuildContext context, GameParams params, Player player) => switch (player) {
  Player.playerOne => params.p1Name ?? (params.vsBot ? context.l10n.you : context.l10n.playerNumber(1)),
  Player.playerTwo => params.p2Name ?? (params.vsBot ? context.l10n.bot : context.l10n.playerNumber(2)),
};

class GameScreen extends HookConsumerWidget {
  final GameParams params;

  const GameScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final showMenu = useState(false);
    final showWin = useState(false);
    final rush = params.variant == GameVariant.resetRush;
    // A player's first Reset Rush game opens with its rules.
    final showRules = useState(rush && !ref.read(resetRushRulesSeenProvider));
    final turnSeconds = params.timeControl.turnSeconds;
    final timer = useState(turnSeconds ?? 0);

    final boardTheme = ref.watch(equippedBoardThemeProvider);
    final isSpeed = turnSeconds != null;

    final moves = movesPlayed(gameState);
    final inProgress = gameState.result == GameResult.inProgress;
    // The first move's clock waits while the rules are open; opened later from the menu, the clock keeps running.
    final showTimer = isSpeed && inProgress && !controller.isBotTurn && !(showRules.value && moves == 0);

    // Player one wears the equipped mascot; the other side gets the fixed "other" one.
    final myCharacter = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final theirCharacter = opponentCharacterFor(myCharacter);
    final p1Moves = gameState.currentPlayer == Player.playerOne && inProgress;
    final p2Moves = gameState.currentPlayer == Player.playerTwo && inProgress;

    String status(bool moving, {required bool isBot}) => !moving
        ? l10n.turnUpNext
        : isBot
        ? l10n.turnThinking
        : l10n.turnYours;

    // Speed timer: only the mover's clock runs (not while the bot thinks); expiry loses the game.
    useEffect(() {
      timer.value = turnSeconds ?? 0;
      if (!showTimer) return null;
      final t = Timer.periodic(const Duration(seconds: 1), (_) {
        if (timer.value <= 1) {
          controller.timeOut();
        } else {
          timer.value--;
        }
      });
      return t.cancel;
    }, [gameState.currentPlayer, showTimer, moves, controller.matchId]);

    // Result waits for the macro line to draw and be read.
    useEffect(() {
      if (gameState.result != GameResult.inProgress) {
        ref.read(interstitialControllerProvider).onMatchFinished();
        final hold = gameState.result == GameResult.tied ? drawHold : winLineHold;
        final t = Timer(hold, () => showWin.value = true);
        return t.cancel;
      }
      return null;
    }, [gameState.result]);

    final undo = useUndoWindow(controller.playerMoves);
    final undoLeft = controller.canUndo ? undo.secondsLeft : null;
    final freeMove = freeMoveLine(
      l10n,
      coachNote(gameState, last: controller.lastMove, previous: controller.previousMove),
      toMove: gameState.currentPlayer,
      nameOf: (side) => side == Player.playerOne && params.vsBot ? l10n.you : _playerName(context, params, side),
      free: isFreeMove(gameState),
      me: params.vsBot ? Player.playerOne : null,
    );

    void closeRules() {
      showRules.value = false;
      ref.read(resetRushRulesSeenProvider.notifier).markSeen();
    }

    // A back gesture must not throw away a running match: it opens the menu, where quitting is a choice.
    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (showRules.value) {
          closeRules();
        } else {
          showMenu.value = !showMenu.value;
        }
      },
      child: Scaffold(
        backgroundColor: boardTheme.screen,
        body: Stack(
          children: [
            Positioned.fill(
              child: MatchSurface(
                child: SafeArea(
                  child: Column(
                    children: [
                      // Header: both players, with the clock (Speed) or the turn count between them.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s16,
                          AppSpacing.s8,
                          AppSpacing.s16,
                          AppSpacing.s8,
                        ),
                        child: Row(
                          spacing: AppSpacing.s8,
                          children: [
                            Expanded(
                              child: PlayerIndicator(
                                name: _playerName(context, params, Player.playerOne),
                                characterId: myCharacter,
                                characterState: CharacterState.idle,
                                side: Player.playerOne,
                                active: p1Moves,
                                status: status(p1Moves, isBot: false),
                              ),
                            ),
                            if (showTimer)
                              SpeedTimer(timer: timer.value)
                            else
                              Text(
                                l10n.matchTurn(inProgress ? moves + 1 : moves),
                                style: AppTypography.style(
                                  AppTypography.label,
                                  weight: FontWeight.w600,
                                  color: boardTheme.screenMuted,
                                ),
                              ),
                            Expanded(
                              child: PlayerIndicator(
                                name: _playerName(context, params, Player.playerTwo),
                                characterId: theirCharacter,
                                characterState: controller.isBotTurn ? CharacterState.thinking : CharacterState.idle,
                                side: Player.playerTwo,
                                active: p2Moves,
                                status: status(p2Moves, isBot: params.vsBot),
                                trailing: true,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Why someone may play anywhere (fixed height so the board does not jump)
                      SizedBox(
                        height: AppSpacing.s56,
                        child: Center(
                          child: switch (freeMove) {
                            final line? => FreeMoveBubble(text: line),
                            null => null,
                          },
                        ),
                      ),

                      // Board: the hero. Chrome stays above and below it.
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                            child: MetaBoardWidget(
                              game: gameState,
                              lastMove: controller.lastMove,
                              onMove: controller.isBotTurn ? null : controller.makeMove,
                            ),
                          ),
                        ),
                      ),

                      // Bottom controls; kept in the layout after the game ends so the board does not resize.
                      Visibility(
                        visible: inProgress,
                        maintainSize: true,
                        maintainState: true,
                        maintainAnimation: true,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s16,
                            AppSpacing.s8,
                            AppSpacing.s16,
                            AppSpacing.s8,
                          ),
                          child: Row(
                            spacing: AppSpacing.s12,
                            children: [
                              Expanded(
                                child: StickerButton(
                                  label: undoLeft == null ? l10n.undo : l10n.undoCountdown(undoLeft),
                                  onPressed: undoLeft == null
                                      ? null
                                      : () {
                                          controller.undoMove();
                                          undo.close();
                                        },
                                  variant: StickerVariant.secondary,
                                  size: StickerSize.medium,
                                ),
                              ),
                              Expanded(
                                child: StickerButton(
                                  label: l10n.menu,
                                  onPressed: () => showMenu.value = true,
                                  variant: StickerVariant.accent,
                                  size: StickerSize.medium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Menu modal
            if (showMenu.value)
              _MenuModal(
                onDismiss: () => showMenu.value = false,
                onRestart: () {
                  controller.resetGame();
                  showMenu.value = false;
                  showWin.value = false;
                },
                onQuit: () => context.go('/home'),
                onRules: rush
                    ? () {
                        showMenu.value = false;
                        showRules.value = true;
                      }
                    : null,
              ),

            if (showRules.value && !(showWin.value && !inProgress)) _RulesModal(onDismiss: closeRules),

            // Result
            if (showWin.value && !inProgress)
              // The takeover covers the board: screen readers must not reach the cells underneath.
              BlockSemantics(
                child: Semantics(
                  scopesRoute: true,
                  explicitChildNodes: true,
                  child: _result(context, ref, controller, showWin, gameState, myCharacter, theirCharacter),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _result(
    BuildContext context,
    WidgetRef ref,
    GameController controller,
    ValueNotifier<bool> showWin,
    GameState gameState,
    String myCharacter,
    String theirCharacter,
  ) {
    final l10n = context.l10n;
    final recap = recapMatch(gameState, bot: params.vsBot ? params.difficulty : null, timedOut: controller.timedOut);
    final winner = recap.winner;
    final winnerIsYou = params.vsBot && winner == Player.playerOne;
    final copy = matchResultCopy(
      l10n,
      recap,
      winnerName: winnerIsYou ? l10n.you : _playerName(context, params, winner ?? Player.playerOne),
      winnerIsYou: winnerIsYou,
    );

    // Winner celebrates (big), loser slumps; a draw leaves both surprised. A loss to the bot is a quiet screen.
    final celebrate = winner != null && !(params.vsBot && winner == Player.playerTwo);
    ResultMascot mascot(Player side) {
      final id = side == Player.playerOne ? myCharacter : theirCharacter;
      if (winner == null) return (characterId: id, state: CharacterState.surprised, side: side, size: 120);
      final won = winner == side;
      final size = celebrate ? (won ? 168.0 : 84.0) : 120.0;
      return (characterId: id, state: won ? CharacterState.victory : CharacterState.defeat, side: side, size: size);
    }

    return MatchResultView(
      celebrate: celebrate,
      jingle: winner == null ? SoundEffect.draw : (celebrate ? SoundEffect.win : SoundEffect.lose),
      headline: copy.headline,
      subline: copy.subline,
      left: mascot(Player.playerOne),
      right: mascot(Player.playerTwo),
      bubble: celebrate ? null : l10n.resultRematchBubble,
      rewards: RewardSummaryView(eventId: controller.rewardEventId),
      // The ad (if the cap allows one) plays before the next game starts, so no Speed clock runs under it.
      onPlayAgain: () async {
        await ref.read(interstitialControllerProvider).maybeShowAtBreak();
        if (!context.mounted) return;
        controller.resetGame();
        showWin.value = false;
      },
      onMenu: () async {
        await ref.read(interstitialControllerProvider).maybeShowAtBreak();
        if (context.mounted) context.go('/home');
      },
    );
  }
}
