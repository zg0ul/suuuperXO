import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';

/// Running totals that counted achievements are measured on.
enum ProgressCounter {
  /// Wins against the bot or online that earned a reward.
  wins,

  /// Daily puzzles solved without a hint, one per day.
  puzzles,
}

/// When an achievement is earned.
sealed class AchievementRule {
  const AchievementRule();
}

/// Earned by one finished match (never a same-device one: there is no single player to credit).
class MatchRule extends AchievementRule {
  const MatchRule(this.test);

  final bool Function(MatchFacts facts) test;
}

/// Earned when [counter] reaches [target]. Shown with progress, like 3/5.
class CountRule extends AchievementRule {
  const CountRule(this.counter, this.target);

  final ProgressCounter counter;
  final int target;
}

class AchievementDefinition {
  const AchievementDefinition({required this.id, required this.xp, required this.coins, required this.rule});

  /// Stable and never reused: it keys the ledger (`achievement:<id>`), analytics and Locker unlocks.
  final String id;
  final int xp;
  final int coins;
  final AchievementRule rule;
}

/// Ids the rest of the app refers to.
abstract final class AchievementIds {
  static const firstVictory = 'first_victory';
  static const fiveWins = 'five_wins';
  static const giantSlayer = 'giant_slayer';
  static const centerStage = 'center_stage';
  static const comeback = 'comeback';
  static const rushWinner = 'rush_winner';
  static const puzzleWeek = 'puzzle_week';
  static const friendWin = 'friend_win';
  static const flawless = 'flawless';
}

bool _anyWin(MatchFacts f) => f.won;
bool _beatImpossible(MatchFacts f) => f.won && f.opponent == OpponentKind.bot && f.bot == BotDifficulty.impossible;
bool _centerStage(MatchFacts f) => f.won && f.capturedCenter == true;
bool _comeback(MatchFacts f) => f.won && f.wasBehindTwoToNothing == true;
bool _rushWin(MatchFacts f) => f.won && f.variant == GameVariant.resetRush;
bool _friendWin(MatchFacts f) => f.won && f.opponent == OpponentKind.online;
bool _flawless(MatchFacts f) => f.won && f.lostABoard == false;

/// Every achievement, in the order the Achievements screen lists them. Adding one: docs/progression.md.
const achievementCatalog = <AchievementDefinition>[
  AchievementDefinition(id: AchievementIds.firstVictory, xp: 20, coins: 20, rule: MatchRule(_anyWin)),
  AchievementDefinition(id: AchievementIds.fiveWins, xp: 50, coins: 50, rule: CountRule(ProgressCounter.wins, 5)),
  AchievementDefinition(id: AchievementIds.giantSlayer, xp: 100, coins: 100, rule: MatchRule(_beatImpossible)),
  AchievementDefinition(id: AchievementIds.centerStage, xp: 20, coins: 10, rule: MatchRule(_centerStage)),
  AchievementDefinition(id: AchievementIds.comeback, xp: 60, coins: 60, rule: MatchRule(_comeback)),
  AchievementDefinition(id: AchievementIds.rushWinner, xp: 30, coins: 30, rule: MatchRule(_rushWin)),
  AchievementDefinition(id: AchievementIds.puzzleWeek, xp: 70, coins: 70, rule: CountRule(ProgressCounter.puzzles, 7)),
  AchievementDefinition(id: AchievementIds.friendWin, xp: 30, coins: 30, rule: MatchRule(_friendWin)),
  AchievementDefinition(id: AchievementIds.flawless, xp: 50, coins: 50, rule: MatchRule(_flawless)),
];

AchievementDefinition? achievementById(String id) {
  for (final a in achievementCatalog) {
    if (a.id == id) return a;
  }
  return null;
}
