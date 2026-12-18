import 'dart:math' as math;

/// XP needed to go from [level] to the next: 100 at level 1, 30 more per level, never more than 600.
int xpToNextLevel(int level) => math.min(100 + 30 * (math.max(level, 1) - 1), 600);

/// Total XP at which [level] is reached. Level 1 is 0 XP, level 10 is 1,980, level 20 is 6,980.
int totalXpForLevel(int level) {
  var total = 0;
  for (var l = 1; l < level; l++) {
    total += xpToNextLevel(l);
  }
  return total;
}

/// Where a total XP sits on the curve.
class LevelProgress {
  const LevelProgress({required this.level, required this.xpIntoLevel, required this.xpForLevel});

  factory LevelProgress.of(int totalXp) {
    var level = 1;
    var rest = math.max(totalXp, 0);
    while (rest >= xpToNextLevel(level)) {
      rest -= xpToNextLevel(level);
      level++;
    }
    return LevelProgress(level: level, xpIntoLevel: rest, xpForLevel: xpToNextLevel(level));
  }

  final int level;

  /// XP earned since this level was reached.
  final int xpIntoLevel;

  /// XP this level needs in all before the next one.
  final int xpForLevel;

  /// 0..1 toward the next level.
  double get fraction => xpIntoLevel / xpForLevel;

  @override
  bool operator ==(Object other) =>
      other is LevelProgress &&
      other.level == level &&
      other.xpIntoLevel == xpIntoLevel &&
      other.xpForLevel == xpForLevel;

  @override
  int get hashCode => Object.hash(level, xpIntoLevel, xpForLevel);
}
