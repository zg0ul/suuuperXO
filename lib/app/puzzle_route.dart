/// The daily puzzle. Pass a `DateTime` as `extra` to open that day; without one it opens on
/// today's. Arrows on the screen step to earlier days.
abstract final class PuzzleRoute {
  static const path = '/puzzle';

  /// The Puzzles tab: today's puzzle, the streak and a calendar of earlier days.
  static const tab = '/puzzles';
}
