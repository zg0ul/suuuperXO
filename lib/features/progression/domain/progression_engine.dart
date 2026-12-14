import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/economy.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

typedef Reward = ({int xp, int coins});

/// The state after an event, and what it paid.
typedef Applied = ({ProgressionState state, RewardReport report});

enum PurchaseFailure { unknownItem, alreadyOwned, notEnoughCoins }

/// Pure reward rules: the same state and event always give the same result, and applying an event that is already
/// in the ledger changes nothing.
abstract final class ProgressionEngine {
  /// Match rewards older than this are refused and forgotten, so the ledger stays small.
  static const matchWindow = Duration(days: 30);

  /// The most match rewards remembered, whatever their age.
  static const maxMatches = 2000;

  /// The base reward for a match, before the daily coin cap. Nothing under [Economy.minMoves].
  static Reward matchReward(MatchFacts facts) {
    if (facts.moveCount < Economy.minMoves) return (xp: 0, coins: 0);
    int pick(({int win, int draw, int loss}) table) => switch (facts.outcome) {
      MatchOutcome.win => table.win,
      MatchOutcome.draw => table.draw,
      MatchOutcome.loss => table.loss,
    };
    switch (facts.opponent) {
      case OpponentKind.sameDevice:
        return (xp: Economy.sameDeviceXp, coins: 0);
      case OpponentKind.online:
        return (xp: pick(Economy.onlineXp), coins: pick(Economy.onlineCoins));
      case OpponentKind.bot:
        final multiplier = facts.bot == null ? 1.0 : Economy.botMultiplier(facts.bot!);
        return (xp: (pick(Economy.botXp) * multiplier).round(), coins: (pick(Economy.botCoins) * multiplier).round());
    }
  }

  static Reward puzzleReward({required bool today, required bool hinted}) => switch ((today, hinted)) {
    (true, false) => Economy.puzzleToday,
    (true, true) => Economy.puzzleTodayHinted,
    _ => Economy.puzzlePastDay,
  };

  /// Pays a finished match once. Null when [matchId] was already paid, or finished too long ago to tell.
  /// [at] is when it finished; [now] is the phone's clock.
  static Applied? applyMatch(
    ProgressionState state, {
    required String matchId,
    required MatchFacts facts,
    required RewardTrust trust,
    required DateTime at,
    required DateTime now,
  }) {
    final eventId = matchEventId(matchId);
    if (state.hasEvent(eventId) || !at.isAfter(now.subtract(matchWindow))) return null;

    final base = matchReward(facts);
    final tooShort = facts.moveCount < Economy.minMoves;
    final day = _day(at);
    final paidToday = state.matches.where((m) => m.paidCoins && _day(m.at) == day).length;
    final capped = base.coins > 0 && paidToday >= Economy.coinMatchesPerDay;
    final coins = capped ? 0 : base.coins;

    final counts = !tooShort && facts.opponent != OpponentKind.sameDevice;
    final wins = state.wins + (counts && facts.won ? 1 : 0);
    final entry = LedgerEntry(id: eventId, at: at, trust: trust, paidCoins: coins > 0);
    final next = state.copyWith(
      xp: state.xp + base.xp,
      coins: state.coins + coins,
      wins: wins,
      matches: _prune([...state.matches, entry], now),
    );
    final unlocked = counts ? _unlock(next, facts) : const <AchievementDefinition>[];
    return _finish(
      next,
      unlocked,
      trust,
      RewardReport(
        eventId: eventId,
        xpBefore: state.xp,
        xp: base.xp,
        coins: coins,
        tooShort: tooShort,
        coinCapReached: capped,
      ),
    );
  }

  /// Pays a solved daily puzzle once per day. [day] is the puzzle's date; [today] whether it is today's.
  static Applied? applyPuzzle(
    ProgressionState state, {
    required DateTime day,
    required bool today,
    required bool hinted,
  }) {
    final key = dayKey(day);
    if (state.puzzleDays.contains(key)) return null;
    final reward = puzzleReward(today: today, hinted: hinted);
    final next = state.copyWith(
      xp: state.xp + reward.xp,
      coins: state.coins + reward.coins,
      puzzles: state.puzzles + (hinted ? 0 : 1),
      puzzleDays: {...state.puzzleDays, key},
    );
    return _finish(
      next,
      _unlock(next, null),
      RewardTrust.offline,
      RewardReport(eventId: puzzleEventId(day), xpBefore: state.xp, xp: reward.xp, coins: reward.coins),
    );
  }

  /// Spends [price] coins on [itemId] in one step: either both happen or neither.
  static ({ProgressionState? state, PurchaseFailure? failure}) purchase(
    ProgressionState state, {
    required String itemId,
    required int price,
  }) {
    if (state.purchased.contains(itemId)) return (state: null, failure: PurchaseFailure.alreadyOwned);
    if (price <= 0) return (state: null, failure: PurchaseFailure.unknownItem);
    if (state.coins < price) return (state: null, failure: PurchaseFailure.notEnoughCoins);
    return (state: state.copyWith(coins: state.coins - price, purchased: {...state.purchased, itemId}), failure: null);
  }

  /// Progress toward a counted achievement: (current, target), or null for a one-match achievement.
  static ({int current, int target})? progressOf(ProgressionState state, AchievementDefinition achievement) =>
      switch (achievement.rule) {
        CountRule(:final counter, :final target) => (current: state.counter(counter), target: target),
        MatchRule() => null,
      };

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _day(DateTime at) => dayKey(at.toLocal());

  /// Achievements [state] now meets that it has not unlocked. [facts] is null for an event that is not a match.
  static List<AchievementDefinition> _unlock(ProgressionState state, MatchFacts? facts) => [
    for (final a in achievementCatalog)
      if (!state.achievements.containsKey(a.id))
        if (switch (a.rule) {
          MatchRule(:final test) => facts != null && test(facts),
          CountRule(:final counter, :final target) => state.counter(counter) >= target,
        })
          a,
  ];

  static Applied _finish(
    ProgressionState state,
    List<AchievementDefinition> unlocked,
    RewardTrust trust,
    RewardReport report,
  ) {
    if (unlocked.isEmpty) return (state: state, report: report);
    final bonusXp = unlocked.fold(0, (sum, a) => sum + a.xp);
    final bonusCoins = unlocked.fold(0, (sum, a) => sum + a.coins);
    return (
      state: state.copyWith(
        xp: state.xp + bonusXp,
        coins: state.coins + bonusCoins,
        achievements: {...state.achievements, for (final a in unlocked) a.id: trust},
      ),
      report: RewardReport(
        eventId: report.eventId,
        xpBefore: report.xpBefore,
        xp: report.xp + bonusXp,
        coins: report.coins + bonusCoins,
        achievements: [for (final a in unlocked) a.id],
        tooShort: report.tooShort,
        coinCapReached: report.coinCapReached,
      ),
    );
  }

  static List<LedgerEntry> _prune(List<LedgerEntry> entries, DateTime now) {
    final cutoff = now.subtract(matchWindow);
    final kept = entries.where((e) => e.at.isAfter(cutoff)).toList()..sort((a, b) => a.at.compareTo(b.at));
    return kept.length <= maxMatches ? kept : kept.sublist(kept.length - maxMatches);
  }
}
