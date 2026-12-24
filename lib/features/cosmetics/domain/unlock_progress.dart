import 'dart:math' as math;

import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

/// What the player has done so far, as far as unlocking Locker items is concerned.
class UnlockContext {
  const UnlockContext({this.matches = 0, this.level = 1, this.achievements = const {}, this.coins = 0});

  /// Finished games Stats counts.
  final int matches;
  final int level;

  /// Unlocked achievement ids.
  final Set<String> achievements;
  final int coins;
}

/// How far a player is toward an [UnlockCondition], measured from data the app already has.
class UnlockProgress {
  final int current;
  final int target;

  const UnlockProgress({required this.current, required this.target});

  /// For [Coins], "can afford it": owning a bought item is the entitlement's business, not progress.
  bool get satisfied => current >= target;

  /// 0..1, for a progress bar.
  double get fraction => target <= 0 ? 1 : (current / target).clamp(0.0, 1.0);

  /// Null means "no measurable progress": the condition cannot be met yet (ranked, purchase, ...).
  static UnlockProgress? of(UnlockCondition condition, {required int matches, UnlockContext? context}) {
    final c = context ?? UnlockContext(matches: matches);
    return switch (condition) {
      Free() => const UnlockProgress(current: 1, target: 1),
      MatchesCompleted(:final count) => UnlockProgress(current: matches, target: count),
      Level(:final level) => UnlockProgress(current: c.level, target: level),
      Achievement(:final id) => UnlockProgress(current: c.achievements.contains(id) ? 1 : 0, target: 1),
      Coins(:final price) => UnlockProgress(current: math.min(c.coins, price), target: price),
      _ => null,
    };
  }
}
