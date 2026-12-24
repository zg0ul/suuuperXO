import 'dart:math' as math;

import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// A mark that was wiped by a Reset Rush capture. Drawn for a moment over its now empty cell.
typedef GhostMark = ({int board, int cell, Player owner});

/// What a Reset Rush wipe looked like, worked out from the state before it and the state after it. Effects only:
/// the state after the wipe is already on the board and playable.
class ResetEffect {
  const ResetEffect({
    required this.resets,
    required this.captured,
    required this.capturer,
    required this.cleared,
    required this.ghosts,
  });

  /// [GameState.resets] after this wipe: an undo or a new match goes below it, which cancels the effect.
  final int resets;

  /// The board whose capture caused the wipe: the shockwave starts there.
  final int captured;
  final Player capturer;

  /// Boards that were open or tied and are now empty.
  final List<int> cleared;

  /// The marks the wipe removed.
  final List<GhostMark> ghosts;
}

bool _won(BoardStatus status) => status == BoardStatus.wonByPlayerOne || status == BoardStatus.wonByPlayerTwo;

/// The wipe between two rendered states of the same match, or null when [next] did not come from [previous] by a
/// wipe. Works on any two snapshots (a local move or an online room update): a wipe is [GameState.resets] going up
/// while moves go up, and the captured board is the one that became won.
ResetEffect? resetEffect({required GameState? previous, required GameState next}) {
  if (previous == null || next.variant != GameVariant.resetRush || previous.variant != next.variant) return null;
  if (next.resets <= previous.resets || next.moveCount <= previous.moveCount) return null;
  int? captured;
  for (var i = 0; i < 9; i++) {
    if (!_won(previous.boards[i].status) && _won(next.boards[i].status)) captured = i;
  }
  if (captured == null) return null;

  final cleared = <int>[];
  final ghosts = <GhostMark>[];
  for (var i = 0; i < 9; i++) {
    final before = previous.boards[i];
    final after = next.boards[i];
    if (i == captured || _won(before.status) || after.status != BoardStatus.active) continue;
    cleared.add(i);
    for (var c = 0; c < 9; c++) {
      final owner = before.cells[c].owner;
      if (owner != null && after.cells[c].owner == null) ghosts.add((board: i, cell: c, owner: owner));
    }
  }
  return ResetEffect(
    resets: next.resets,
    captured: captured,
    capturer: next.boards[captured].status == BoardStatus.wonByPlayerOne ? Player.playerOne : Player.playerTwo,
    cleared: cleared,
    ghosts: ghosts,
  );
}

/// The wipe's timeline, as fractions of [ResetTiming.total]. Tuned by feel: the small board's line draws first
/// (as in Classic), the shockwave leaves as the big mark lands, and each board dissolves and settles as the wave
/// reaches it.
abstract final class ResetTiming {
  static const total = Duration(milliseconds: 900);

  /// The shockwave leaves the captured board as its big mark lands (the haptic and the sound play here).
  static const waveStart = 0.36;

  /// The wave reaches the farthest board this much later.
  static const waveTravel = 0.36;

  /// How long a wiped mark takes to dissolve once the wave reaches it.
  static const dissolve = 0.16;

  /// How long a cleared board takes to dip and settle back once the wave reaches it.
  static const settle = 0.28;

  /// Farthest centre-to-centre distance between two boards, in board pitches (corner board to corner board).
  static final _farthest = math.sqrt(8);

  /// The wave leaves from just inside the captured board's edge.
  static const _startRadius = 0.45;

  /// The wave front's distance from the captured board's centre at [t], in board pitches (one board plus a gap).
  /// It eases out across the board in [waveTravel], then drifts on while it fades.
  static double waveRadius(double t) {
    final across = phase(t, waveStart, waveTravel);
    final after = phase(t, waveStart + waveTravel, 1 - waveStart - waveTravel);
    return _startRadius + _farthest * (1 - math.pow(1 - across, 2)) + 0.6 * after;
  }

  /// When the wave front reaches board [index], or a point [dx], [dy] pitches from that board's centre: the
  /// inverse of [waveRadius].
  static double hitAt(int captured, int index, {double dx = 0, double dy = 0}) {
    final x = (index % 3) - (captured % 3) + dx;
    final y = (index ~/ 3) - (captured ~/ 3) + dy;
    final reach = ((math.sqrt(x * x + y * y) - _startRadius) / _farthest).clamp(0.0, 1.0);
    return waveStart + waveTravel * (1 - math.sqrt(1 - reach));
  }

  /// 0 before [start], 1 after [start] + [length], linear between.
  static double phase(double t, double start, double length) => ((t - start) / length).clamp(0.0, 1.0);
}
