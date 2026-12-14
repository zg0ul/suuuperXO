import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';

enum PuzzlePhase {
  /// The puzzle is being made.
  loading,

  /// It could not be made. Nothing has ever hit this; the screen still offers a way back.
  unavailable,
  yourMove,

  /// Your move is being checked.
  checking,

  /// The opponent is about to answer.
  replying,
  solved,

  /// Your move let the opponent escape; their escape is on the board.
  missed,
}

typedef PuzzleMove = ({int boardIdx, int cellIdx});

typedef PuzzleView = ({
  DailyPuzzle? puzzle,
  GameState? game,
  PuzzleMove? lastMove,

  /// Your moves left to win in, counting the one you are about to make.
  int movesLeft,
  PuzzlePhase phase,

  /// A ringed winning cell, after Hint.
  PuzzleMove? hint,
  bool hinting,

  /// A hint was shown at some point, on this visit or an earlier one, so a win does not count toward the streak.
  bool hintUsed,
});

/// How long the opponent seems to think before answering, so the answer is seen arriving.
final puzzleReplyPauseProvider = Provider<Duration>((ref) => const Duration(milliseconds: 600));

/// Plays one day's puzzle: checks each of your moves exactly and answers with the opponent's most stubborn reply.
class PuzzleController extends Notifier<PuzzleView> {
  PuzzleController(this.day);

  final DateTime day;
  Position? _position;
  DailyPuzzle? _puzzle;
  int _movesLeft = 0;
  bool _hintUsed = false;

  /// Bumped by every new move and retry, so an answer to an older position is dropped.
  int _turn = 0;

  @override
  PuzzleView build() {
    _hintUsed = _hintUsed || ref.read(puzzleProgressProvider.notifier).wasHinted(day);
    final async = ref.watch(dailyPuzzleProvider(day));
    final puzzle = async.value;
    if (puzzle == null) {
      return _view(phase: async.hasError ? PuzzlePhase.unavailable : PuzzlePhase.loading);
    }
    _puzzle = puzzle;
    return _reset();
  }

  PuzzleView _reset() {
    final puzzle = _puzzle!;
    _turn++;
    _position = puzzle.start;
    _movesLeft = puzzle.winIn;
    return _view(phase: PuzzlePhase.yourMove, lastMove: _decode(puzzle.lastMove));
  }

  /// Back to the starting position. A hint already seen stays seen.
  void retry() {
    if (_puzzle == null) return;
    state = _reset();
  }

  Future<void> move(int boardIdx, int cellIdx) async {
    final position = _position;
    final m = boardIdx * 9 + cellIdx;
    if (state.phase != PuzzlePhase.yourMove || position == null || !position.moves().contains(m)) return;
    final turn = ++_turn;
    final engine = ref.read(puzzleEngineProvider);
    final after = position.copy()..play(m);
    _position = after;
    state = _view(phase: PuzzlePhase.checking, lastMove: (boardIdx: boardIdx, cellIdx: cellIdx));
    final judged = await engine.judge(position, m, _movesLeft);
    if (!ref.mounted || turn != _turn) return;

    if (judged.verdict == PuzzleVerdict.solved) {
      state = _view(phase: PuzzlePhase.solved, lastMove: state.lastMove);
      if (!_hintUsed) await ref.read(puzzleProgressProvider.notifier).markSolved(day);
      return;
    }
    state = _view(phase: PuzzlePhase.replying, lastMove: state.lastMove);
    await Future<void>.delayed(ref.read(puzzleReplyPauseProvider));
    if (!ref.mounted || turn != _turn) return;
    final reply = judged.reply;
    if (reply != null) after.play(reply);
    final replyMove = reply == null ? state.lastMove : _decode(reply);
    if (judged.verdict == PuzzleVerdict.missed) {
      state = _view(phase: PuzzlePhase.missed, lastMove: replyMove);
      return;
    }
    _movesLeft--;
    state = _view(phase: PuzzlePhase.yourMove, lastMove: replyMove);
  }

  /// Rings a winning cell. The day then no longer counts toward the streak.
  Future<void> showHint() async {
    final position = _position;
    if (state.phase != PuzzlePhase.yourMove || position == null || state.hinting || state.hint != null) return;
    final turn = _turn;
    _hintUsed = true;
    // Not awaited: the phone's copy changes at once, and saving must not hold up the hint.
    unawaited(ref.read(puzzleProgressProvider.notifier).markHinted(day));
    state = _view(phase: state.phase, lastMove: state.lastMove, hinting: true);
    final m = await ref.read(puzzleEngineProvider).solution(position, _movesLeft);
    if (!ref.mounted || turn != _turn) return;
    state = _view(phase: state.phase, lastMove: state.lastMove, hint: m == null ? null : _decode(m));
  }

  PuzzleView _view({required PuzzlePhase phase, PuzzleMove? lastMove, PuzzleMove? hint, bool hinting = false}) => (
    puzzle: _puzzle,
    game: _position?.toState(),
    lastMove: lastMove,
    movesLeft: _movesLeft,
    phase: phase,
    hint: hint,
    hinting: hinting,
    hintUsed: _hintUsed,
  );

  static PuzzleMove _decode(int m) => (boardIdx: m ~/ 9, cellIdx: m % 9);
}
