import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_price.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/data/progression_store.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_engine.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

import '../../support/recording_analytics.dart';

final _now = DateTime(2026, 12, 15, 18);

MatchFacts _win({GameVariant variant = GameVariant.classic, OpponentKind opponent = OpponentKind.bot}) => MatchFacts(
  variant: variant,
  opponent: opponent,
  bot: opponent == OpponentKind.bot ? BotDifficulty.medium : null,
  outcome: MatchOutcome.win,
  moveCount: 30,
);

void main() {
  late SharedPreferences prefs;
  late RecordingAnalytics analytics;
  late ProviderContainer container;

  ProviderContainer make({bool withStorage = true}) {
    final c = ProviderContainer(
      overrides: [
        if (withStorage) sharedPreferencesProvider.overrideWithValue(prefs),
        appAnalyticsProvider.overrideWithValue(analytics),
        progressionClockProvider.overrideWithValue(() => _now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> start([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    prefs = await SharedPreferences.getInstance();
    analytics = RecordingAnalytics();
    container = make();
  }

  ProgressionController progression() => container.read(progressionProvider.notifier);

  test('a reward is saved on the phone and survives a restart', () async {
    await start();
    final report = progression().recordMatch(matchId: 'a', facts: _win(), trust: RewardTrust.offline)!;
    expect(report.xp, 30 + 20, reason: 'medium win plus first_victory');
    expect(container.read(rewardReportProvider('match:a')), same(report));
    await pumpEventQueue();
    expect(ProgressionStore(prefs).load().xp, 50);
    final restarted = make();
    expect(restarted.read(progressionProvider).xp, 50);
    expect(
      restarted.read(progressionProvider.notifier).recordMatch(matchId: 'a', facts: _win(), trust: RewardTrust.offline),
      isNull,
      reason: 'the ledger survives the restart too',
    );
  });

  test('logs achievements, every level crossed, and the Locker items they unlock', () async {
    await start();
    // Level 3 (230 XP) unlocks Doodle; rush_winner unlocks Neon Arcade.
    progression().recordMatch(matchId: 'a', facts: _win(), trust: RewardTrust.offline);
    final report = progression().recordMatch(
      matchId: 'b',
      facts: _win(variant: GameVariant.resetRush),
      trust: RewardTrust.offline,
    )!;
    expect(report.achievements, [AchievementIds.rushWinner]);
    expect(report.cosmetics, ['board.neon_arcade']);
    // 50 + 60 XP crosses into level 2.
    expect(analytics.events, [
      'achievement_unlocked first_victory',
      'achievement_unlocked rush_winner',
      'level_up 2',
      'cosmetic_unlocked board.neon_arcade achievement',
    ]);
    analytics.events.clear();
    var i = 0;
    while (container.read(levelProgressProvider).level < 3) {
      progression().recordMatch(matchId: 'more-${i++}', facts: _win(), trust: RewardTrust.offline);
    }
    expect(analytics.events, containsAllInOrder(['level_up 3', 'cosmetic_unlocked symbol.doodle level']));
  });

  test('Level, Achievement and Coins items become owned through progression', () async {
    await start();
    final owns = container.read(entitlementsProvider).owns;
    expect(owns('symbol.doodle'), isFalse);
    expect(owns('board.neon_arcade'), isFalse);
    expect(owns('board.obsidian_gold'), isFalse);

    progression().recordMatch(
      matchId: 'rush',
      facts: _win(variant: GameVariant.resetRush),
      trust: RewardTrust.offline,
    );
    expect(container.read(entitlementsProvider).owns('board.neon_arcade'), isTrue);

    var i = 0;
    while (container.read(levelProgressProvider).level < 3) {
      progression().recordMatch(matchId: 'w${i++}', facts: _win(), trust: RewardTrust.offline);
    }
    expect(container.read(entitlementsProvider).owns('symbol.doodle'), isTrue);
    expect(container.read(loadoutProvider.notifier).equip('symbol.doodle'), isTrue);
  });

  test('buying needs enough coins; a purchase spends them and owns the item at once', () async {
    await start();
    expect(progression().buy('board.obsidian_gold'), PurchaseFailure.notEnoughCoins);
    expect(container.read(coinBalanceProvider), 0);
    expect(analytics.events, isEmpty);

    await start({ProgressionStore.key: '{"coins": 1000}'});
    expect(container.read(unlockProgressProvider('board.obsidian_gold'))!.satisfied, isTrue, reason: 'affordable');
    expect(
      container.read(entitlementsProvider).owns('board.obsidian_gold'),
      isFalse,
      reason: 'affordable is not owned',
    );
    expect(progression().buy('board.obsidian_gold'), isNull);
    expect(container.read(coinBalanceProvider), 100);
    expect(container.read(entitlementsProvider).owns('board.obsidian_gold'), isTrue);
    expect(analytics.events, ['cosmetic_unlocked board.obsidian_gold coins']);
    expect(progression().buy('board.obsidian_gold'), PurchaseFailure.alreadyOwned);
    expect(container.read(coinBalanceProvider), 100);
    expect(progression().buy('board.forest'), PurchaseFailure.unknownItem, reason: 'not sold for coins');
    await pumpEventQueue();
    expect(ProgressionStore(prefs).load().purchased, {'board.obsidian_gold'});
  });

  test('every coin item is priced by its rarity', () {
    for (final item in cosmeticCatalog) {
      if (item.unlock case Coins(:final price)) expect(price, coinPrice(item.rarity), reason: item.id);
    }
  });

  test('an item equipped before it was gated stays owned; a new player has to earn it', () async {
    await start({'loadout.boardTheme': 'board.obsidian_gold', 'loadout.symbolStyle': 'symbol.doodle'});
    expect(container.read(entitlementsProvider).owns('board.obsidian_gold'), isTrue);
    expect(container.read(equippedBoardThemeProvider).id, 'board.obsidian_gold');
    expect(container.read(equippedSymbolStyleProvider), 'symbol.doodle');
    expect(container.read(entitlementsProvider).owns('board.neon_arcade'), isFalse);
    await pumpEventQueue();
    expect(
      prefs.getStringList('cosmetics.grandfathered_v1'),
      unorderedEquals(['board.obsidian_gold', 'symbol.doodle']),
    );

    await start();
    expect(container.read(entitlementsProvider).owns('board.obsidian_gold'), isFalse);
    // Equipping something new later never grandfathers it: the list was taken once.
    await pumpEventQueue();
    await prefs.setString('loadout.boardTheme', 'board.obsidian_gold');
    final later = make();
    expect(later.read(entitlementsProvider).owns('board.obsidian_gold'), isFalse);
  });

  test('a synced online result pays like the room would, once, and is marked verified', () async {
    await start();
    final result = OnlineResult(
      matchId: 'server-1',
      completedAt: _now.toUtc(),
      outcome: MatchOutcome.win,
      turnSeconds: null,
      moveCount: 40,
    );
    final report = progression().recordOnlineResult(result)!;
    expect(report.achievements, [AchievementIds.firstVictory, AchievementIds.friendWin]);
    expect(container.read(progressionProvider).matches.single.trust, RewardTrust.verifiedOnline);
    expect(progression().recordOnlineResult(result), isNull);
  });

  test('puzzle rewards go through the same ledger', () async {
    await start();
    final day = DateTime(2026, 12, 15);
    expect(progression().puzzleRewarded(day), isFalse);
    expect(progression().recordPuzzle(day: day, today: true, hinted: false)!.coins, 8);
    expect(progression().puzzleRewarded(day), isTrue);
    expect(progression().recordPuzzle(day: day, today: true, hinted: false), isNull);
  });

  test('without storage, progress lives in memory and nothing throws', () async {
    await start();
    final bare = make(withStorage: false);
    final report = bare
        .read(progressionProvider.notifier)
        .recordMatch(matchId: 'x', facts: _win(), trust: RewardTrust.offline);
    expect(report, isNotNull);
    expect(bare.read(progressionProvider).xp, 50);
    expect(ProgressionEngine.matchWindow, const Duration(days: 30));
  });
}
