import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/onboarding/domain/tutorial_script.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

part 'tutorial_screen_parts/tutorial_progress_dots.dart';
part 'tutorial_screen_parts/tutorial_guide.dart';

/// Interactive first-run tutorial: Ola walks the player through the core rule on the real board,
/// with scripted game states and the real [GameRepository] for every move. [onDone] fires on Skip and on finish.
class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen> {
  static const _olaReplyDelay = Duration(milliseconds: 900);

  final _repo = GameRepository();
  GameState _game = tutorialStart();
  var _phase = TutorialPhase.winBoard;
  ({int boardIdx, int cellIdx})? _lastMove;
  bool _nudge = false;
  int _sentCell = 0; // the cell the player picked in step two
  int _replyCell = 0; // Ola's scripted answer
  Timer? _reply;

  @override
  void dispose() {
    _reply?.cancel();
    super.dispose();
  }

  bool get _playerMoves =>
      _phase == TutorialPhase.winBoard || _phase == TutorialPhase.sendsOla || _phase == TutorialPhase.followRule;

  void _play(int board, int cell) {
    // Taps can land before the rebuild that disables the board (e.g. two quick taps in step two).
    if (!_playerMoves || !_repo.isValidMove(_game, board, cell)) return;
    // Steps one and two only accept the scripted cell; step two also avoids the finished centre board.
    final rejected = switch (_phase) {
      TutorialPhase.winBoard => cell != tutorialWinCell,
      TutorialPhase.sendsOla => cell == tutorialWinBoard,
      _ => false,
    };
    if (rejected) {
      ref.read(hapticsProvider).select();
      setState(() => _nudge = true);
      return;
    }
    setState(() {
      _game = _repo.makeMove(_game, board, cell);
      _lastMove = (boardIdx: board, cellIdx: cell);
      _nudge = false;
      switch (_phase) {
        case TutorialPhase.winBoard:
          _phase = TutorialPhase.boardWon;
        case TutorialPhase.sendsOla:
          _sentCell = cell;
          _phase = TutorialPhase.olaThinking;
          _reply = Timer(_olaReplyDelay, _olaReplies);
        default:
          _phase = TutorialPhase.finish;
      }
    });
  }

  void _olaReplies() {
    setState(() {
      _replyCell = tutorialReplyCell(_game, _sentCell);
      _game = _repo.makeMove(_game, _sentCell, _replyCell);
      _lastMove = (boardIdx: _sentCell, cellIdx: _replyCell);
      _phase = TutorialPhase.followRule;
    });
  }

  void _next() {
    ref.read(hapticsProvider).select();
    setState(() {
      _game = tutorialSendState();
      _lastMove = null;
      _phase = TutorialPhase.sendsOla;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, line, mood) = switch (_phase) {
      TutorialPhase.winBoard => (
        l10n.tutorialStep1Title,
        _nudge ? l10n.tutorialStep1Nudge : l10n.tutorialStep1Prompt,
        _nudge ? CharacterState.surprised : CharacterState.idle,
      ),
      TutorialPhase.boardWon => (l10n.tutorialStep1Title, l10n.tutorialStep1Won, CharacterState.happy),
      TutorialPhase.sendsOla => (
        l10n.tutorialStep2Title,
        _nudge ? l10n.tutorialStep2Nudge : l10n.tutorialStep2Prompt,
        _nudge ? CharacterState.surprised : CharacterState.idle,
      ),
      TutorialPhase.olaThinking => (
        l10n.tutorialStep2Title,
        l10n.tutorialStep2Thinking(l10n.tutorialPosition('$_sentCell')),
        CharacterState.thinking,
      ),
      TutorialPhase.followRule => (
        l10n.tutorialStep3Title,
        l10n.tutorialStep3Prompt(l10n.tutorialPosition('$_replyCell')),
        CharacterState.idle,
      ),
      TutorialPhase.finish => (l10n.tutorialFinishTitle, l10n.tutorialFinishPrompt, CharacterState.victory),
    };
    final finished = _phase == TutorialPhase.finish;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  _ProgressDots(current: _phase.dot),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        ref.read(hapticsProvider).select();
                        widget.onDone();
                      },
                      child: Text(
                        l10n.skip,
                        style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.muted),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.headlineSmall, weight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.s16),
              Expanded(
                child: Center(
                  child: MetaBoardWidget(game: _game, lastMove: _lastMove, onMove: _playerMoves ? _play : null),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              _TutorialGuide(mood: mood, line: line),
              const SizedBox(height: AppSpacing.s16),
              if (finished) ...[
                Text(
                  l10n.tutorialFreeMove,
                  textAlign: TextAlign.center,
                  style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.muted),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
              if (finished)
                StickerButton(label: l10n.tutorialLetsPlay, onPressed: widget.onDone)
              else if (_phase == TutorialPhase.boardWon)
                StickerButton(label: l10n.tutorialNext, onPressed: _next)
              else
                const SizedBox(height: AppSpacing.s80),
              const SizedBox(height: AppSpacing.s16),
            ],
          ),
        ),
      ),
    );
  }
}
