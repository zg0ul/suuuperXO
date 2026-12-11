import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

/// How far a player is toward an [UnlockCondition], measured from data the app already has.
class UnlockProgress {
  final int current;
  final int target;

  const UnlockProgress({required this.current, required this.target});

  bool get satisfied => current >= target;

  /// 0..1, for a progress bar.
  double get fraction => target <= 0 ? 1 : (current / target).clamp(0.0, 1.0);

  /// Null means "no measurable progress": the condition cannot be met yet (level, achievement, purchase, ...).
  static UnlockProgress? of(UnlockCondition condition, {required int matches}) => switch (condition) {
    Free() => const UnlockProgress(current: 1, target: 1),
    MatchesCompleted(:final count) => UnlockProgress(current: matches, target: count),
    _ => null,
  };
}
