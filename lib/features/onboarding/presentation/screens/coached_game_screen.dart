import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match_recap.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/coach_copy.dart';
import 'package:suuuperxo/features/game/presentation/match_result_copy.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/undo_window.dart';
import 'package:suuuperxo/features/game/presentation/widgets/board_pointer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_result_view.dart';
import 'package:suuuperxo/features/game/presentation/widgets/match_surface.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/player_indicator.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'coached_game_screen_parts/coach_card.dart';
part 'coached_game_screen_parts/done_panel.dart';

/// The practice game from How to play: a real match against an easy bot, with a coach that explains each move.
/// An arrow shows which board a move sends the other side to, and Hint rings a good cell. Once every
/// [CoachLesson] has come up, or after [practiceMoves], the player can go play for real or keep practicing with
/// the coach quiet.
/// Start the match with [CoachedGameScreen.start] before showing this.
class CoachedGameScreen extends HookConsumerWidget {
  const CoachedGameScreen({super.key, required this.onLeave, required this.onPlayForReal});

  /// The player skipped, or left from the result.
  final VoidCallback onLeave;

  /// The player has seen every rule and chose a real game.
  final VoidCallback onPlayForReal;

  /// How long the rival thinks once the player lets it play: long enough to see the thinking face.
  static const botPause = Duration(milliseconds: 800);

  /// After this many of the player's moves, practice offers to end even if a board has not finished yet.
  static const practiceMoves = 8;

  /// Starts the coached match on [controller]. The rival waits for Next, so no tip is cut short.
  static void start(GameController controller) =>
      controller.startGame(bot: BotDifficulty.easy, botPause: botPause, botWaits: true, countsInStats: false);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final game = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final theme = ref.watch(equippedBoardThemeProvider);
    final marks = ref.watch(markColorsProvider);
    final showResult = useState(false);
    // A hint, a hint being worked out, and the rival thinking each belong to the position they started in, so
    // any move or undo clears them without a rebuild of their own.
    final hintAt = useState<(GameState, CoachMove)?>(null);
    final hintingAt = useState<GameState?>(null);
    final thinkingAt = useState<GameState?>(null);
    // Rules seen happening in this practice, and whether the player chose to play on without the coach.
    final lessons = useMemoized(() => <CoachLesson>{});
    final quiet = useState(false);
    final doneLogged = useRef(false);

    final myCharacter = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final rivalCharacter = opponentCharacterFor(myCharacter);
    final rival = characterById(rivalCharacter)?.name(l10n) ?? l10n.bot;

    final hint = identical(hintAt.value?.$1, game) ? hintAt.value?.$2 : null;
    final hinting = identical(hintingAt.value, game);
    final thinking = identical(thinkingAt.value, game);
    final moves = movesPlayed(game);
    final inProgress = game.result == GameResult.inProgress;
    final botTurn = controller.isBotTurn;
    final last = controller.lastMove;
    final note = coachNote(game, last: last, previous: controller.previousMove);
    final tip = quiet.value ? null : coachLines(l10n, note, toMove: game.currentPlayer, rival: rival);
    final rivalThinking = thinking || (quiet.value && botTurn);
    final undo = useUndoWindow(controller.playerMoves);
    final undoLeft = controller.canUndo && !rivalThinking ? undo.secondsLeft : null;
    // Each position is built before the player sees it, so noting its lessons here misses none.
    lessons.addAll(coachLessons(note));
    // Done once every rule has come up, or after enough moves that the rest is luck: a board may not finish for
    // a long time. Shown on the player's turn, under the tip about the rival's answer.
    final yourMoves = (moves + 1) ~/ 2;
    final learned = lessons.length == CoachLesson.values.length || yourMoves >= practiceMoves;
    final showDone = inProgress && !quiet.value && !botTurn && learned;
    useEffect(() {
      if (showDone && !doneLogged.value) {
        doneLogged.value = true;
        ref.read(appAnalyticsProvider).practiceComplete();
      }
      return null;
    }, [showDone]);

    void keepPracticing() {
      ref.read(hapticsProvider).select();
      quiet.value = true;
      controller.stopWaiting();
    }

    void letRivalPlay() {
      ref.read(hapticsProvider).select();
      thinkingAt.value = game;
      controller.letBotPlay();
    }

    useEffect(() {
      if (inProgress) return null;
      final hold = game.result == GameResult.tied ? drawHold : winLineHold;
      final t = Timer(hold, () => showResult.value = true);
      return t.cancel;
    }, [game.result]);

    Future<void> askHint() async {
      ref.read(hapticsProvider).select();
      final asked = game;
      hintingAt.value = asked;
      final move = await chooseBotMoveAsync(asked, BotDifficulty.hard);
      // The position moved on (undo, or the board was played) while the hint was worked out.
      if (!context.mounted || !identical(ref.read(gameControllerProvider), asked) || move == null) return;
      hintAt.value = (asked, move);
    }

    final lastMover = note.lastMover;
    final arrowColor = lastMover == Player.playerTwo ? marks.o : marks.x;

    return Scaffold(
      backgroundColor: theme.screen,
      body: Stack(
        children: [
          Positioned.fill(
            child: MatchSurface(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s8),
                      child: Row(
                        spacing: AppSpacing.s8,
                        children: [
                          Expanded(
                            child: PlayerIndicator(
                              name: l10n.you,
                              characterId: myCharacter,
                              characterState: CharacterState.idle,
                              side: Player.playerOne,
                              active: inProgress && !botTurn,
                              status: inProgress && !botTurn ? l10n.turnYours : l10n.turnUpNext,
                            ),
                          ),
                          Text(
                            l10n.matchTurn(inProgress ? moves + 1 : moves),
                            style: AppTypography.style(
                              AppTypography.label,
                              weight: FontWeight.w600,
                              color: theme.screenMuted,
                            ),
                          ),
                          Expanded(
                            child: PlayerIndicator(
                              name: rival,
                              characterId: rivalCharacter,
                              characterState: rivalThinking ? CharacterState.thinking : CharacterState.idle,
                              side: Player.playerTwo,
                              active: botTurn,
                              status: rivalThinking
                                  ? l10n.turnThinking
                                  : (botTurn ? l10n.coachRivalWaiting : l10n.turnUpNext),
                              trailing: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Quiet, the coach steps aside and the board takes the room.
                    if (!quiet.value)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                        child: _CoachCard(title: tip?.title, body: tip?.body),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6),
                      child: Text(
                        l10n.coachGoal,
                        textAlign: TextAlign.center,
                        style: AppTypography.style(
                          AppTypography.label,
                          weight: FontWeight.w600,
                          color: theme.screenMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: MetaBoardWidget(
                                    game: game,
                                    lastMove: last,
                                    onMove: botTurn ? null : controller.makeMove,
                                  ),
                                ),
                                Positioned.fill(
                                  // A hint replaces the arrow: the two crossing on one board read as one shape.
                                  child: BoardPointer(
                                    from: inProgress && !quiet.value && hint == null ? last : null,
                                    hint: hint,
                                    color: hint != null ? marks.x : arrowColor,
                                    halo: theme.preview,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (showDone)
                      _DonePanel(rival: rival, onPlayForReal: onPlayForReal, onKeepPracticing: keepPracticing)
                    else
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
                            spacing: AppSpacing.s8,
                            children: [
                              Expanded(
                                child: StickerButton(
                                  label: undoLeft == null ? l10n.undo : l10n.undoCountdown(undoLeft),
                                  // While the rival waits, Undo takes back the move it is waiting to answer.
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
                              // On the rival's turn, the middle button lets it play once the tip has been read.
                              Expanded(
                                child: botTurn && !quiet.value
                                    ? StickerButton(
                                        label: l10n.coachNext,
                                        onPressed: thinking ? null : letRivalPlay,
                                        size: StickerSize.medium,
                                      )
                                    : StickerButton(
                                        label: l10n.coachHint,
                                        onPressed: botTurn || hinting || hint != null ? null : askHint,
                                        size: StickerSize.medium,
                                      ),
                              ),
                              Expanded(
                                child: StickerButton(
                                  label: l10n.skip,
                                  onPressed: () {
                                    ref.read(hapticsProvider).select();
                                    onLeave();
                                  },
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
          if (showResult.value && !inProgress)
            BlockSemantics(
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                child: _result(context, controller, game, showResult, myCharacter, rivalCharacter, rival),
              ),
            ),
        ],
      ),
    );
  }

  Widget _result(
    BuildContext context,
    GameController controller,
    GameState game,
    ValueNotifier<bool> showResult,
    String myCharacter,
    String rivalCharacter,
    String rival,
  ) {
    final l10n = context.l10n;
    final recap = recapMatch(game, bot: BotDifficulty.easy);
    final winner = recap.winner;
    final copy = matchResultCopy(
      l10n,
      recap,
      winnerName: winner == Player.playerOne ? l10n.you : rival,
      winnerIsYou: winner == Player.playerOne,
    );
    final celebrate = winner == Player.playerOne;
    ResultMascot mascot(Player side) {
      final id = side == Player.playerOne ? myCharacter : rivalCharacter;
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
      onPlayAgain: () {
        controller.resetGame();
        showResult.value = false;
      },
      onMenu: onLeave,
      menuLabel: l10n.lockerBack,
    );
  }
}
