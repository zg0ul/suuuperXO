import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/rooms/data/firebase_results_source.dart';
import 'package:suuuperxo/features/stats/application/online_results_sync.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';

class _Source implements OnlineResultsSource {
  _Source(this.results);
  final List<OnlineResult>? results;
  int calls = 0;

  @override
  Future<List<OnlineResult>?> fetchRecent(int limit, {bool Function(String matchId)? skip}) async {
    calls++;
    return results?.where((r) => !(skip?.call(r.matchId) ?? false)).toList();
  }
}

OnlineResult result(String id, DateTime at, MatchOutcome outcome, {int? turn}) =>
    OnlineResult(matchId: id, completedAt: at, outcome: outcome, turnSeconds: turn, moveCount: 12);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('merges unseen results with server dates, outcome and mode, newest first', () async {
    final store = MatchHistoryStore();
    final older = DateTime(2026, 12, 1);
    final newer = DateTime(2026, 12, 5);
    final source = _Source([result('old', older, MatchOutcome.loss), result('new', newer, MatchOutcome.win, turn: 15)]);
    expect(await syncOnlineResults(source, store), 2);
    final list = await store.load();
    expect(list.map((m) => m.matchId), ['new', 'old']);
    expect(list.first.completedAt, newer);
    expect(list.first.mode, GameMode.speed);
    expect(list.first.outcome, MatchOutcome.win);
    expect(list.last.outcome, MatchOutcome.loss);
    expect(list.every((m) => m.online && m.bot == null), isTrue);
  });

  test('is idempotent across syncs and keeps an in-app entry untouched', () async {
    final store = MatchHistoryStore();
    final inApp = MatchSummary(
      matchId: 'a',
      completedAt: DateTime(2026, 12, 6),
      mode: GameMode.classic,
      bot: null,
      outcome: MatchOutcome.win,
      moveCount: 30,
      online: true,
    );
    await store.recordOnce(inApp);
    final source = _Source([
      result('a', DateTime(2026, 12, 5), MatchOutcome.loss),
      result('b', DateTime(2026, 12, 4), MatchOutcome.draw),
    ]);
    expect(await syncOnlineResults(source, store), 1);
    expect(await syncOnlineResults(source, store), 0);
    final list = await store.load();
    expect(list.map((m) => m.matchId), ['a', 'b']);
    expect(list.first.completedAt, inApp.completedAt);
  });

  test('does not re-insert matches evicted by the display cap', () async {
    final store = MatchHistoryStore();
    final base = DateTime(2026, 1, 1);
    final all = [
      for (var i = 0; i < MatchHistoryStore.maxMatches + 5; i++)
        result('m$i', base.add(Duration(days: i)), MatchOutcome.win),
    ];
    final source = _Source(all);
    expect(await syncOnlineResults(source, store), all.length);
    final list = await store.load();
    expect(list, hasLength(MatchHistoryStore.maxMatches));
    expect(list.any((m) => m.matchId == 'm0'), isFalse);
    expect(await syncOnlineResults(source, store), 0);
    expect(await store.load(), hasLength(MatchHistoryStore.maxMatches));
  });

  test('orders by completion date even when recorded out of order', () async {
    final store = MatchHistoryStore();
    MatchSummary at(String id, int day) => MatchSummary(
      matchId: id,
      completedAt: DateTime(2026, 12, day),
      mode: GameMode.classic,
      bot: null,
      outcome: MatchOutcome.win,
      moveCount: 1,
    );
    await store.record(at('mid', 5));
    await store.record(at('late', 9));
    await store.record(at('early', 1));
    expect((await store.load()).map((m) => m.matchId), ['late', 'mid', 'early']);
  });

  test('a source failure or missing session leaves history unchanged', () async {
    final store = MatchHistoryStore();
    expect(await syncOnlineResults(_Source(null), store), 0);
    expect(await store.load(), isEmpty);
  });

  test('without a stored session the Firebase source returns null without touching Firebase', () async {
    // Firebase is not initialized in unit tests, so any Firebase access would throw.
    expect(await FirebaseResultsSource().fetchRecent(50), isNull);
  });

  test('syncing never reads the interstitial controller, so synced matches add no ad count', () async {
    final container = ProviderContainer(
      overrides: [
        onlineResultsSourceProvider.overrideWithValue(_Source([result('s', DateTime(2026, 12, 2), MatchOutcome.win)])),
        interstitialControllerProvider.overrideWith((ref) => throw StateError('ad counter touched')),
      ],
    );
    addTearDown(container.dispose);
    await container.read(onlineResultsSyncProvider.future);
    expect((await MatchHistoryStore().load()).map((m) => m.matchId), ['s']);
  });
}
