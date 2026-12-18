/// A rule set the board is played under. The board, screens, rooms and bot are shared; only the rules differ.
///
/// [wire] is the id stored in rooms, results and local history. It never changes once shipped, and an id this build
/// does not know is never read as [classic] (see [GameVariant.fromWire]).
enum GameVariant {
  /// Ultimate Tic-Tac-Toe: three small boards in a line win.
  classic('classic'),

  /// Capturing a small board clears every other unclaimed board. Three captured boards in a line, or a majority of
  /// the nine, win.
  resetRush('reset_rush');

  const GameVariant(this.wire);

  final String wire;

  /// Null for an id this build does not know (a newer app's variant). Absent means [classic]: everything stored
  /// before variants existed was Classic.
  static GameVariant? fromWire(Object? value) {
    if (value == null) return classic;
    for (final variant in values) {
      if (variant.wire == value) return variant;
    }
    return null;
  }
}

/// Where the next player may move right after a capture has cleared the boards.
enum ResetRouting {
  /// Anywhere: the player who just lost a board picks where the fight restarts.
  free,

  /// The usual rule: the captured cell sends them to the matching board.
  forced,
}

/// Reset Rush settings. Playtest knobs, kept in one place and mirrored in `functions/src/game_rules.ts`.
class ResetRushRules {
  const ResetRushRules({this.routing = ResetRouting.free, this.majority = 5});

  final ResetRouting routing;

  /// Captured boards that win outright, so a long match always has an end in sight. Null turns it off.
  final int? majority;

  static const standard = ResetRushRules();
}
