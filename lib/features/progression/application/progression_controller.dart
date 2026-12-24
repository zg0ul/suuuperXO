import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/progression/application/match_facts_builder.dart';
import 'package:suuuperxo/features/progression/data/progression_store.dart';
import 'package:suuuperxo/features/progression/domain/level_curve.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_engine.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

final progressionStoreProvider = Provider<ProgressionStore>(
  (ref) => ProgressionStore(ref.watch(sharedPreferencesProvider)),
);

/// The phone's clock for rewards; tests fix it.
final progressionClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// XP, coins, achievements and purchases, kept on the phone.
final progressionProvider = NotifierProvider<ProgressionController, ProgressionState>(ProgressionController.new);

/// The player's level and how far into it.
final levelProgressProvider = Provider<LevelProgress>((ref) => ref.watch(progressionProvider.select((s) => s.level)));

final coinBalanceProvider = Provider<int>((ref) => ref.watch(progressionProvider.select((s) => s.coins)));

/// What recent events paid, by event id (`match:<id>`, `puzzle:<day>`), for the reward summary. Memory only: a
/// result reopened after a restart shows no summary, since it was already paid.
final rewardReportsProvider = NotifierProvider<RewardReports, Map<String, RewardReport>>(RewardReports.new);

/// Null until [eventId] has been paid in this session.
final rewardReportProvider = Provider.autoDispose.family<RewardReport?, String>(
  (ref, eventId) => ref.watch(rewardReportsProvider.select((reports) => reports[eventId])),
);

class RewardReports extends Notifier<Map<String, RewardReport>> {
  static const _kept = 12;

  @override
  Map<String, RewardReport> build() => const {};

  void add(RewardReport report) {
    final next = {...state}..remove(report.eventId);
    next[report.eventId] = report;
    state = Map.unmodifiable(Map.fromEntries(next.entries.skip(next.length > _kept ? next.length - _kept : 0)));
  }
}

/// Applies rewards and purchases. Every method is synchronous and idempotent, never throws, and saves in the
/// background: progression must never hold up or break a match (invariant 4). Nothing here touches the network.
class ProgressionController extends Notifier<ProgressionState> {
  ProgressionStore? _store;

  @override
  ProgressionState build() {
    try {
      _store = ref.watch(progressionStoreProvider);
      return _store!.load();
    } on Object catch (e) {
      // No storage (some tests): progress lives in memory only.
      _store = null;
      debugPrint('Progression: storage unavailable (${e.runtimeType}); progress kept in memory only');
      return ProgressionState.empty;
    }
  }

  /// Pays a finished, non-practice match once per [matchId]. [at] is when it finished (default now). Returns what
  /// it paid, or null when it was already paid or something failed.
  RewardReport? recordMatch({
    required String matchId,
    required MatchFacts facts,
    required RewardTrust trust,
    DateTime? at,
  }) => _guard(() {
    final now = ref.read(progressionClockProvider)();
    return ProgressionEngine.applyMatch(state, matchId: matchId, facts: facts, trust: trust, at: at ?? now, now: now);
  });

  /// Pays a finished local game (bot or same device), replaying [moves] to see when boards were captured.
  RewardReport? recordLocalMatch({
    required String matchId,
    required List<({int boardIdx, int cellIdx})> moves,
    required GameState finalPosition,
    required BotDifficulty? bot,
    GameRepository? rules,
  }) {
    final MatchFacts facts;
    try {
      facts = localMatchFacts(moves: moves, finalPosition: finalPosition, bot: bot, rules: rules);
    } on Object catch (e) {
      debugPrint('Progression: could not read match $matchId: $e');
      return null;
    }
    return recordMatch(matchId: matchId, facts: facts, trust: RewardTrust.offline);
  }

  /// Pays an online result the server recorded (synced into Stats). It has no board, so the achievements that need
  /// one are skipped.
  RewardReport? recordOnlineResult(OnlineResult result) => recordMatch(
    matchId: result.matchId,
    facts: MatchFacts(
      variant: result.variant,
      opponent: OpponentKind.online,
      outcome: result.outcome,
      moveCount: result.moveCount,
    ),
    trust: RewardTrust.verifiedOnline,
    at: result.completedAt.toLocal(),
  );

  /// Pays a solved daily puzzle once per day.
  RewardReport? recordPuzzle({required DateTime day, required bool today, required bool hinted}) =>
      _guard(() => ProgressionEngine.applyPuzzle(state, day: day, today: today, hinted: hinted));

  bool puzzleRewarded(DateTime day) => state.puzzleDays.contains(ProgressionEngine.dayKey(day));

  /// Buys a coin-priced Locker item: the coins and the item change together, or nothing does.
  PurchaseFailure? buy(String itemId) {
    final def = cosmeticById(itemId);
    final unlock = def?.unlock;
    if (def == null || unlock is! Coins || def.availability != Availability.available) {
      return PurchaseFailure.unknownItem;
    }
    try {
      final result = ProgressionEngine.purchase(state, itemId: itemId, price: unlock.price);
      final next = result.state;
      if (next == null) return result.failure;
      _commit(next);
      ref.read(appAnalyticsProvider).cosmeticUnlocked(item: itemId, source: 'coins');
      return null;
    } on Object catch (e) {
      debugPrint('Progression: purchase failed: $e');
      return PurchaseFailure.unknownItem;
    }
  }

  RewardReport? _guard(Applied? Function() apply) {
    try {
      final before = state;
      final applied = apply();
      if (applied == null) return null;
      final unlockedItems = _newItems(before, applied.state);
      final report = applied.report.withCosmetics([for (final u in unlockedItems) u.id]);
      _commit(applied.state);
      _log(before, applied.state, report, unlockedItems);
      ref.read(rewardReportsProvider.notifier).add(report);
      return report;
    } on Object catch (e) {
      debugPrint('Progression: reward failed: $e');
      return null;
    }
  }

  void _commit(ProgressionState next) {
    state = next;
    final store = _store;
    if (store == null) return;
    unawaited(
      store.save(next).catchError((Object e) {
        debugPrint('Progression: save failed: $e');
        return false;
      }),
    );
  }

  void _log(
    ProgressionState before,
    ProgressionState after,
    RewardReport report,
    List<({String id, String source})> items,
  ) {
    final analytics = ref.read(appAnalyticsProvider);
    for (final id in report.achievements) {
      analytics.achievementUnlocked(id);
    }
    for (var level = before.level.level + 1; level <= after.level.level; level++) {
      analytics.levelUp(level);
    }
    for (final item in items) {
      analytics.cosmeticUnlocked(item: item.id, source: item.source);
    }
  }

  /// Locker items a level or an achievement unlocked between [before] and [after].
  static List<({String id, String source})> _newItems(ProgressionState before, ProgressionState after) => [
    for (final item in cosmeticCatalog)
      if (item.availability == Availability.available)
        if (switch (item.unlock) {
          Level(:final level) => before.level.level < level && after.level.level >= level,
          Achievement(:final id) => !before.achievements.containsKey(id) && after.achievements.containsKey(id),
          _ => false,
        })
          (id: item.id, source: item.unlock is Level ? 'level' : 'achievement'),
  ];
}
