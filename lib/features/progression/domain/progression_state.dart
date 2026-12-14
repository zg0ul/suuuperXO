import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/level_curve.dart';

/// The ledger key of a match's reward, local or online.
String matchEventId(String matchId) => 'match:$matchId';

/// The ledger key of a daily puzzle's reward: one per calendar day.
String puzzleEventId(DateTime day) =>
    'puzzle:${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

/// How far a reward can be trusted. Everything is local today; this marks what a future server ledger could
/// reconcile (see docs/progression.md).
enum RewardTrust {
  /// Decided on this phone: bot and same-device games, puzzles. A modified app could forge it.
  offline('offline'),

  /// Paid for an outcome the server decided: a finished private-room match.
  verifiedOnline('verified_online');

  const RewardTrust(this.wire);
  final String wire;

  static RewardTrust? fromWire(Object? value) {
    for (final t in values) {
      if (t.wire == value) return t;
    }
    return null;
  }
}

/// A match reward already applied, kept only to refuse the same match twice and to count the day's paid matches.
class LedgerEntry {
  const LedgerEntry({required this.id, required this.at, required this.trust, required this.paidCoins});

  /// `match:<matchId>`.
  final String id;

  /// When the match finished.
  final DateTime at;
  final RewardTrust trust;

  /// True when the match paid coins, so it counts toward the daily coin cap.
  final bool paidCoins;
}

/// Everything progression keeps on the phone. Immutable; [ProgressionEngine] makes the next one.
class ProgressionState {
  const ProgressionState({
    this.xp = 0,
    this.coins = 0,
    this.wins = 0,
    this.puzzles = 0,
    this.achievements = const {},
    this.purchased = const {},
    this.matches = const [],
    this.puzzleDays = const {},
  });

  static const empty = ProgressionState();

  /// Total XP ever earned; the level is derived from it.
  final int xp;

  /// The coin balance.
  final int coins;

  /// Rewarded wins against the bot or online ([ProgressCounter.wins]).
  final int wins;

  /// Daily puzzles solved without a hint ([ProgressCounter.puzzles]).
  final int puzzles;

  /// Unlocked achievement ids, each with the trust of the event that unlocked it. Doubles as the
  /// `achievement:<id>` ledger: an achievement is paid once, ever.
  final Map<String, RewardTrust> achievements;

  /// Locker items bought with coins.
  final Set<String> purchased;

  /// Recent match rewards, oldest first, bounded by [ProgressionEngine.matchWindow] and [ProgressionEngine.maxMatches].
  final List<LedgerEntry> matches;

  /// `yyyy-mm-dd` of every puzzle day already rewarded (the `puzzle:<day>` ledger). At most one per calendar day.
  final Set<String> puzzleDays;

  LevelProgress get level => LevelProgress.of(xp);

  int counter(ProgressCounter counter) => switch (counter) {
    ProgressCounter.wins => wins,
    ProgressCounter.puzzles => puzzles,
  };

  bool hasEvent(String eventId) {
    if (eventId.startsWith('puzzle:')) return puzzleDays.contains(eventId.substring('puzzle:'.length));
    if (eventId.startsWith('achievement:')) return achievements.containsKey(eventId.substring('achievement:'.length));
    return matches.any((m) => m.id == eventId);
  }

  ProgressionState copyWith({
    int? xp,
    int? coins,
    int? wins,
    int? puzzles,
    Map<String, RewardTrust>? achievements,
    Set<String>? purchased,
    List<LedgerEntry>? matches,
    Set<String>? puzzleDays,
  }) => ProgressionState(
    xp: xp ?? this.xp,
    coins: coins ?? this.coins,
    wins: wins ?? this.wins,
    puzzles: puzzles ?? this.puzzles,
    achievements: achievements ?? this.achievements,
    purchased: purchased ?? this.purchased,
    matches: matches ?? this.matches,
    puzzleDays: puzzleDays ?? this.puzzleDays,
  );
}

/// What one event paid, for the reward summary.
class RewardReport {
  const RewardReport({
    required this.eventId,
    required this.xpBefore,
    this.xp = 0,
    this.coins = 0,
    this.achievements = const [],
    this.cosmetics = const [],
    this.tooShort = false,
    this.coinCapReached = false,
  });

  final String eventId;

  /// Total XP before this event, so the bar can fill from where it was.
  final int xpBefore;

  /// Gained, achievement bonuses included.
  final int xp;
  final int coins;

  /// Achievement ids unlocked by this event.
  final List<String> achievements;

  /// Locker item ids this event unlocked (by level or achievement). Filled in by the application layer.
  final List<String> cosmetics;

  /// The match was too short to earn anything.
  final bool tooShort;

  /// The day's paid matches were used up, so this one paid XP only.
  final bool coinCapReached;

  LevelProgress get before => LevelProgress.of(xpBefore);
  LevelProgress get after => LevelProgress.of(xpBefore + xp);
  int get levelsGained => after.level - before.level;

  bool get isEmpty => xp == 0 && coins == 0 && achievements.isEmpty && cosmetics.isEmpty;

  RewardReport withCosmetics(List<String> ids) => RewardReport(
    eventId: eventId,
    xpBefore: xpBefore,
    xp: xp,
    coins: coins,
    achievements: achievements,
    cosmetics: ids,
    tooShort: tooShort,
    coinCapReached: coinCapReached,
  );
}
