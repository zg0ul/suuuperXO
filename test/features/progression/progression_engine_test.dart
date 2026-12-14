import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_engine.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

final _now = DateTime(2026, 12, 15, 18);

MatchFacts _facts({
  OpponentKind opponent = OpponentKind.bot,
  BotDifficulty? bot = BotDifficulty.medium,
  MatchOutcome outcome = MatchOutcome.win,
  int moves = 30,
  GameVariant variant = GameVariant.classic,
  List<bool?>? boards,
  List<Capture>? captures,
}) => MatchFacts(
  variant: variant,
  opponent: opponent,
  bot: opponent == OpponentKind.bot ? bot : null,
  outcome: outcome,
  moveCount: moves,
  boardOwners: boards,
  captures: captures,
);

/// The player owns [mine], the opponent [theirs]; the rest are open.
List<bool?> _boards({Set<int> mine = const {}, Set<int> theirs = const {}}) => [
  for (var i = 0; i < 9; i++)
    if (mine.contains(i)) true else if (theirs.contains(i)) false else null,
];

Applied _apply(
  ProgressionState state,
  MatchFacts facts, {
  String id = 'm1',
  DateTime? at,
  RewardTrust trust = RewardTrust.offline,
}) => ProgressionEngine.applyMatch(state, matchId: id, facts: facts, trust: trust, at: at ?? _now, now: _now)!;

/// Unlocks from one match on an empty state.
List<String> _unlocks(MatchFacts facts) => _apply(ProgressionState.empty, facts).report.achievements;

void main() {
  group('match rewards', () {
    test('the bot pays by outcome times the difficulty multiplier, rounded', () {
      final expected = {
        BotDifficulty.easy: [(15, 5), (9, 3), (6, 1)],
        BotDifficulty.medium: [(30, 10), (18, 5), (12, 2)],
        BotDifficulty.hard: [(39, 13), (23, 7), (16, 3)],
        BotDifficulty.impossible: [(48, 16), (29, 8), (19, 3)],
      };
      for (final MapEntry(key: bot, value: rows) in expected.entries) {
        final outcomes = [MatchOutcome.win, MatchOutcome.draw, MatchOutcome.loss];
        for (var i = 0; i < 3; i++) {
          final r = ProgressionEngine.matchReward(_facts(bot: bot, outcome: outcomes[i]));
          expect((r.xp, r.coins), rows[i], reason: '$bot ${outcomes[i]}');
        }
      }
    });

    test('online pays 40/24/16 XP and 12/6/3 coins; same device 10 XP and no coins', () {
      Reward r(OpponentKind o, MatchOutcome m) => ProgressionEngine.matchReward(_facts(opponent: o, outcome: m));
      expect(r(OpponentKind.online, MatchOutcome.win), (xp: 40, coins: 12));
      expect(r(OpponentKind.online, MatchOutcome.draw), (xp: 24, coins: 6));
      expect(r(OpponentKind.online, MatchOutcome.loss), (xp: 16, coins: 3));
      for (final m in MatchOutcome.values) {
        expect(r(OpponentKind.sameDevice, m), (xp: 10, coins: 0));
      }
    });

    test('Classic and Reset Rush pay the same', () {
      for (final o in [OpponentKind.bot, OpponentKind.online, OpponentKind.sameDevice]) {
        expect(
          ProgressionEngine.matchReward(_facts(opponent: o, variant: GameVariant.resetRush)),
          ProgressionEngine.matchReward(_facts(opponent: o)),
        );
      }
    });

    test('fewer than 10 moves pays nothing and counts nothing, but is still remembered', () {
      final applied = _apply(ProgressionState.empty, _facts(opponent: OpponentKind.online, moves: 9));
      expect(applied.report.tooShort, isTrue);
      expect((applied.state.xp, applied.state.coins, applied.state.wins), (0, 0, 0));
      expect(applied.report.achievements, isEmpty, reason: 'a resigned 4-move "win" unlocks nothing');
      expect(applied.state.hasEvent('match:m1'), isTrue);
      expect(
        ProgressionEngine.applyMatch(
          applied.state,
          matchId: 'm1',
          facts: _facts(),
          trust: RewardTrust.offline,
          at: _now,
          now: _now,
        ),
        isNull,
      );
      expect(_apply(ProgressionState.empty, _facts(moves: 10)).state.xp, greaterThan(0));
    });

    test('coins stop after 15 paid matches in a local day; XP keeps flowing; the next day pays again', () {
      var state = ProgressionState.empty;
      for (var i = 0; i < 15; i++) {
        state = _apply(
          state,
          _facts(outcome: MatchOutcome.loss),
          id: 'd1-$i',
          at: _now,
        ).state;
      }
      expect(state.coins, 15 * 2);
      final capped = _apply(
        state,
        _facts(outcome: MatchOutcome.loss),
        id: 'd1-15',
        at: _now,
      );
      expect((capped.report.xp, capped.report.coins, capped.report.coinCapReached), (12, 0, true));
      final sameDevice = _apply(state, _facts(opponent: OpponentKind.sameDevice), id: 'sd');
      expect(sameDevice.report.coinCapReached, isFalse, reason: 'a match that never pays coins is not capped');

      final tomorrow = _now.add(const Duration(days: 1));
      final next = ProgressionEngine.applyMatch(
        capped.state,
        matchId: 'd2-0',
        facts: _facts(outcome: MatchOutcome.loss),
        trust: RewardTrust.offline,
        at: tomorrow,
        now: tomorrow,
      )!;
      expect(next.report.coins, 2);
    });

    test('same-device matches never fill the daily coin cap', () {
      var state = ProgressionState.empty;
      for (var i = 0; i < 20; i++) {
        state = _apply(state, _facts(opponent: OpponentKind.sameDevice), id: 'sd-$i').state;
      }
      expect(_apply(state, _facts(outcome: MatchOutcome.loss), id: 'bot').report.coins, 2);
    });

    test('the same match id pays once; a rematch has a new id and pays again', () {
      final first = _apply(ProgressionState.empty, _facts(), id: 'room-a');
      final again = ProgressionEngine.applyMatch(
        first.state,
        matchId: 'room-a',
        facts: _facts(),
        trust: RewardTrust.verifiedOnline,
        at: _now,
        now: _now,
      );
      expect(again, isNull);
      final rematch = _apply(first.state, _facts(), id: 'room-b');
      expect(rematch.state.xp, first.state.xp + 30);
    });

    test('marks each reward with its trust', () {
      final online = _apply(
        ProgressionState.empty,
        _facts(opponent: OpponentKind.online),
        trust: RewardTrust.verifiedOnline,
      );
      expect(online.state.matches.single.trust, RewardTrust.verifiedOnline);
      expect(online.state.achievements[AchievementIds.firstVictory], RewardTrust.verifiedOnline);
    });

    test('a match older than the ledger window is refused, and old entries are forgotten', () {
      final old = _now.subtract(ProgressionEngine.matchWindow);
      expect(
        ProgressionEngine.applyMatch(
          ProgressionState.empty,
          matchId: 'old',
          facts: _facts(),
          trust: RewardTrust.verifiedOnline,
          at: old,
          now: _now,
        ),
        isNull,
      );
      final kept = _apply(ProgressionState.empty, _facts(), id: 'a', at: old.add(const Duration(hours: 1))).state;
      final later = _now.add(const Duration(days: 2));
      final next = ProgressionEngine.applyMatch(
        kept,
        matchId: 'b',
        facts: _facts(),
        trust: RewardTrust.offline,
        at: later,
        now: later,
      )!;
      expect(next.state.matches.map((m) => m.id), ['match:b']);
    });
  });

  group('achievements', () {
    test('first_victory: any win against the bot or online, never same device or a loss', () {
      expect(_unlocks(_facts()), contains(AchievementIds.firstVictory));
      expect(_unlocks(_facts(opponent: OpponentKind.online)), contains(AchievementIds.firstVictory));
      expect(_unlocks(_facts(opponent: OpponentKind.sameDevice)), isEmpty);
      expect(_unlocks(_facts(outcome: MatchOutcome.loss)), isEmpty);
      expect(_unlocks(_facts(outcome: MatchOutcome.draw)), isEmpty);
    });

    test('five_wins after five rewarded wins, with progress before', () {
      var state = ProgressionState.empty;
      final five = achievementById(AchievementIds.fiveWins)!;
      for (var i = 0; i < 4; i++) {
        state = _apply(state, _facts(), id: 'w$i').state;
      }
      expect(ProgressionEngine.progressOf(state, five), (current: 4, target: 5));
      expect(state.achievements.containsKey(AchievementIds.fiveWins), isFalse);
      state = _apply(state, _facts(opponent: OpponentKind.sameDevice), id: 'sd').state;
      expect(state.wins, 4, reason: 'same-device wins do not count');
      state = _apply(state, _facts(moves: 5), id: 'short').state;
      expect(state.wins, 4, reason: 'too-short wins do not count');
      final fifth = _apply(state, _facts(bot: BotDifficulty.easy), id: 'w4');
      expect(fifth.report.achievements, [AchievementIds.fiveWins]);
    });

    test('giant_slayer: a win against the Impossible bot only', () {
      expect(_unlocks(_facts(bot: BotDifficulty.impossible)), contains(AchievementIds.giantSlayer));
      expect(_unlocks(_facts(bot: BotDifficulty.hard)), isNot(contains(AchievementIds.giantSlayer)));
      expect(
        _unlocks(_facts(bot: BotDifficulty.impossible, outcome: MatchOutcome.loss)),
        isNot(contains(AchievementIds.giantSlayer)),
      );
    });

    test('center_stage: win having captured the center board', () {
      expect(_unlocks(_facts(boards: _boards(mine: {4}))), contains(AchievementIds.centerStage));
      expect(_unlocks(_facts(boards: _boards(theirs: {4}))), isNot(contains(AchievementIds.centerStage)));
      expect(
        _unlocks(
          _facts(
            outcome: MatchOutcome.loss,
            boards: _boards(mine: {4}),
          ),
        ),
        isNot(contains(AchievementIds.centerStage)),
      );
      expect(_unlocks(_facts()), isNot(contains(AchievementIds.centerStage)), reason: 'no board seen');
    });

    test('comeback: win after trailing 0-2 in boards; skipped when the order is unknown', () {
      const behind = [
        Capture(board: 4, mine: false, move: 20),
        Capture(board: 2, mine: false, move: 30),
        Capture(board: 0, mine: true, move: 40),
      ];
      expect(_unlocks(_facts(captures: behind)), contains(AchievementIds.comeback));
      expect(_unlocks(_facts(captures: behind, outcome: MatchOutcome.loss)), isNot(contains(AchievementIds.comeback)));
      const traded = [
        Capture(board: 4, mine: false, move: 20),
        Capture(board: 0, mine: true, move: 25),
        Capture(board: 2, mine: false, move: 30),
      ];
      expect(_unlocks(_facts(captures: traded)), isNot(contains(AchievementIds.comeback)));
      expect(
        _unlocks(
          _facts(
            boards: _boards(mine: {0, 3, 6}, theirs: {2, 4}),
          ),
        ),
        isNot(contains(AchievementIds.comeback)),
        reason: 'the same final board, order unknown: not guessed',
      );
    });

    test('rush_winner: a Reset Rush win against the bot or online', () {
      expect(_unlocks(_facts(variant: GameVariant.resetRush)), contains(AchievementIds.rushWinner));
      expect(
        _unlocks(_facts(variant: GameVariant.resetRush, opponent: OpponentKind.online)),
        contains(AchievementIds.rushWinner),
      );
      expect(_unlocks(_facts()), isNot(contains(AchievementIds.rushWinner)));
      expect(_unlocks(_facts(variant: GameVariant.resetRush, opponent: OpponentKind.sameDevice)), isEmpty);
      expect(
        _unlocks(_facts(variant: GameVariant.resetRush, outcome: MatchOutcome.draw)),
        isNot(contains(AchievementIds.rushWinner)),
      );
    });

    test('friend_win: an online win only', () {
      expect(_unlocks(_facts(opponent: OpponentKind.online)), contains(AchievementIds.friendWin));
      expect(_unlocks(_facts()), isNot(contains(AchievementIds.friendWin)));
      expect(
        _unlocks(_facts(opponent: OpponentKind.online, outcome: MatchOutcome.loss)),
        isNot(contains(AchievementIds.friendWin)),
      );
    });

    test('flawless: a win without losing a board; unknown boards are not guessed', () {
      expect(_unlocks(_facts(boards: _boards(mine: {0, 1, 2}))), contains(AchievementIds.flawless));
      expect(
        _unlocks(
          _facts(
            boards: _boards(mine: {0, 1, 2}, theirs: {5}),
          ),
        ),
        isNot(contains(AchievementIds.flawless)),
      );
      expect(_unlocks(_facts()), isNot(contains(AchievementIds.flawless)));
    });

    test('puzzle_week after seven puzzles solved without a hint', () {
      var state = ProgressionState.empty;
      for (var d = 1; d <= 6; d++) {
        state = ProgressionEngine.applyPuzzle(state, day: DateTime(2026, 12, d), today: false, hinted: false)!.state;
      }
      state = ProgressionEngine.applyPuzzle(state, day: DateTime(2026, 12, 7), today: false, hinted: true)!.state;
      expect(state.puzzles, 6, reason: 'a hinted solve does not count');
      final seventh = ProgressionEngine.applyPuzzle(state, day: DateTime(2026, 12, 8), today: true, hinted: false)!;
      expect(seventh.report.achievements, [AchievementIds.puzzleWeek]);
      expect(seventh.report.xp, 25 + 70);
      expect(seventh.report.coins, 8 + 70);
    });

    test('achievements pay their bonus once, inside the same report', () {
      final first = _apply(
        ProgressionState.empty,
        _facts(
          bot: BotDifficulty.impossible,
          boards: _boards(mine: {4}),
        ),
      );
      expect(first.report.achievements, [
        AchievementIds.firstVictory,
        AchievementIds.giantSlayer,
        AchievementIds.centerStage,
        AchievementIds.flawless,
      ]);
      expect(first.report.xp, 48 + 20 + 100 + 20 + 50);
      expect(first.report.coins, 16 + 20 + 100 + 10 + 50);
      final second = _apply(
        first.state,
        _facts(
          bot: BotDifficulty.impossible,
          boards: _boards(mine: {4}),
        ),
        id: 'm2',
      );
      expect(second.report.achievements, isEmpty);
      expect(second.report.xp, 48);
    });

    test('every achievement has a unique id and a positive reward', () {
      final ids = achievementCatalog.map((a) => a.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(ids, hasLength(9));
      for (final a in achievementCatalog) {
        expect(a.xp > 0 && a.coins > 0, isTrue, reason: a.id);
      }
    });
  });

  group('puzzles', () {
    test('today without a hint 25 XP + 8 coins, with a hint 10 XP, another day 5 XP; once per day', () {
      final today = ProgressionEngine.applyPuzzle(
        ProgressionState.empty,
        day: DateTime(2026, 12, 15),
        today: true,
        hinted: false,
      )!;
      expect((today.report.xp, today.report.coins, today.report.eventId), (25, 8, 'puzzle:2026-12-15'));
      expect(
        ProgressionEngine.applyPuzzle(today.state, day: DateTime(2026, 12, 15), today: true, hinted: false),
        isNull,
      );
      final hinted = ProgressionEngine.applyPuzzle(
        ProgressionState.empty,
        day: DateTime(2026, 12, 15),
        today: true,
        hinted: true,
      )!;
      expect((hinted.report.xp, hinted.report.coins), (10, 0));
      final past = ProgressionEngine.applyPuzzle(
        ProgressionState.empty,
        day: DateTime(2026, 12, 14),
        today: false,
        hinted: false,
      )!;
      expect((past.report.xp, past.report.coins), (5, 0));
    });
  });

  group('purchases', () {
    test('spends coins and records the item together, or does neither', () {
      const rich = ProgressionState(coins: 1000);
      final poor = ProgressionEngine.purchase(const ProgressionState(coins: 899), itemId: 'board.x', price: 900);
      expect((poor.state, poor.failure), (null, PurchaseFailure.notEnoughCoins));
      final bought = ProgressionEngine.purchase(rich, itemId: 'board.x', price: 900);
      expect(bought.state!.coins, 100);
      expect(bought.state!.purchased, {'board.x'});
      final twice = ProgressionEngine.purchase(bought.state!.copyWith(coins: 5000), itemId: 'board.x', price: 900);
      expect(twice.failure, PurchaseFailure.alreadyOwned);
    });
  });
}
