import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/progression/domain/level_curve.dart';

void main() {
  test('each level needs 30 XP more than the last, from 100, capped at 600', () {
    expect([for (var l = 1; l <= 5; l++) xpToNextLevel(l)], [100, 130, 160, 190, 220]);
    expect(xpToNextLevel(17), 580);
    expect(xpToNextLevel(18), 600);
    expect(xpToNextLevel(50), 600);
  });

  test('milestones match docs/progression.md', () {
    expect(totalXpForLevel(1), 0);
    expect(totalXpForLevel(2), 100);
    expect(totalXpForLevel(5), 580);
    expect(totalXpForLevel(10), 1980);
    expect(totalXpForLevel(20), 6980);
  });

  test('LevelProgress places a total on the curve', () {
    expect(LevelProgress.of(0), const LevelProgress(level: 1, xpIntoLevel: 0, xpForLevel: 100));
    expect(LevelProgress.of(99).level, 1);
    expect(LevelProgress.of(100), const LevelProgress(level: 2, xpIntoLevel: 0, xpForLevel: 130));
    expect(LevelProgress.of(1979).level, 9);
    expect(LevelProgress.of(1980).level, 10);
    expect(LevelProgress.of(6980).level, 20);
    expect(LevelProgress.of(-5).level, 1, reason: 'never below level 1');
    expect(LevelProgress.of(165).fraction, closeTo(65 / 130, 1e-9));
  });
}
