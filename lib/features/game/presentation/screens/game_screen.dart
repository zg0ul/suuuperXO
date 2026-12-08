import 'dart:async';
import 'dart:math';

import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/shared/widgets/app_btn.dart';
import 'package:suuuperxo/shared/widgets/avatar_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'game_screen_parts/player_indicator.dart';
part 'game_screen_parts/speed_timer.dart';
part 'game_screen_parts/menu_modal.dart';
part 'game_screen_parts/win_overlay.dart';
part 'game_screen_parts/stat_chip.dart';

String _playerName(BuildContext context, GameParams params, Player player) => switch (player) {
  Player.playerOne => params.p1Name ?? context.l10n.playerNumber(1),
  Player.playerTwo => params.p2Name ?? (params.vsBot ? context.l10n.bot : context.l10n.playerNumber(2)),
};

int _movesPlayed(GameState g) => g.boards.fold(0, (sum, b) => sum + b.cells.where((c) => c.owner != null).length);

/// The mover may pick any open board (no constraint, or sent to a finished board), after the opening move.
bool _isFreeMove(GameState g, int moves) =>
    g.result == GameResult.inProgress &&
    moves > 0 &&
    (g.nextBoardIndex == null || g.boards[g.nextBoardIndex!].status != BoardStatus.active);

class GameScreen extends HookConsumerWidget {
  final GameParams params;

  const GameScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final marks = ref.watch(accentColorsProvider);
    final showMenu = useState(false);
    final showWin = useState(false);
    final timer = useState(15);

    final xColor = marks.x;
    final oColor = marks.o;
    final isSpeed = params.mode == GameMode.speed;

    final moves = _movesPlayed(gameState);
    final inProgress = gameState.result == GameResult.inProgress;
    final showTimer = isSpeed && inProgress && !controller.isBotTurn;

    final curColor = gameState.currentPlayer == Player.playerOne ? xColor : oColor;

    // Speed timer: only the mover's clock runs (not while the bot thinks); expiry loses the game.
    useEffect(() {
      timer.value = 15;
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

    // Win overlay waits for the macro line to draw and be read.
    useEffect(() {
      if (gameState.result != GameResult.inProgress) {
        ref.read(interstitialControllerProvider).onMatchFinished();
        final hold = gameState.result == GameResult.tied ? drawHold : winLineHold;
        final t = Timer(hold, () => showWin.value = true);
        return t.cancel;
      }
      return null;
    }, [gameState.result]);

    final canUndo = controller.canUndo;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.03),
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                  child: Row(
                    children: [
                      _PlayerIndicator(
                        name: _playerName(context, params, Player.playerOne),
                        avatarSeed: params.p1Avatar,
                        color: xColor,
                        active: gameState.currentPlayer == Player.playerOne,
                        symbol: 'X',
                        reverse: false,
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showTimer)
                              _SpeedTimer(timer: timer.value, color: curColor)
                            else
                              Text(
                                context.l10n.matchTurn(inProgress ? moves + 1 : moves),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: AppTypography.labelSmall,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            const SizedBox(height: AppSpacing.s4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: curColor,
                                boxShadow: [BoxShadow(color: curColor.withValues(alpha: 0.6), blurRadius: 8)],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _PlayerIndicator(
                        name: _playerName(context, params, Player.playerTwo),
                        avatarSeed: params.p2Avatar,
                        color: oColor,
                        active: gameState.currentPlayer == Player.playerTwo,
                        symbol: 'O',
                        reverse: true,
                      ),
                    ],
                  ),
                ),

                // Free-move hint (fixed height so the board does not jump)
                SizedBox(
                  height: AppSpacing.s20,
                  child: _isFreeMove(gameState, moves)
                      ? Text(
                          context.l10n.freeMoveHint,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: AppTypography.bodySmall,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      : null,
                ),

                // Board
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s8),
                      child: MetaBoardWidget(
                        game: gameState,
                        lastMove: controller.lastMove,
                        onMove: controller.isBotTurn ? null : controller.makeMove,
                      ),
                    ),
                  ),
                ),

                // Bottom controls
                if (gameState.result == GameResult.inProgress)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s10, AppSpacing.s20, AppSpacing.s16),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: canUndo ? controller.undoMove : null,
                          child: Text(
                            context.l10n.undoMove,
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: AppTypography.bodySmall,
                              color: canUndo ? AppTheme.textSecondary : AppTheme.textSecondary.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => showMenu.value = true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Text(
                              context.l10n.menu,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: AppTypography.bodySmall,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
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
            ),

          // Win overlay
          if (showWin.value && gameState.result != GameResult.inProgress)
            _WinOverlay(
              gameState: gameState,
              params: params,
              timedOut: controller.timedOut,
              xColor: xColor,
              oColor: oColor,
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
            ),
        ],
      ),
    );
  }
}
