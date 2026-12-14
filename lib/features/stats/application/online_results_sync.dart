import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

/// Merges the server's per-player results into local Stats, so matches that ended while the app was closed
/// still count, dated by the server's completion time. Returns how many were newly added.
/// Best-effort: any failure leaves local history as it was. [onNew] sees each newly added result (for rewards).
Future<int> syncOnlineResults(
  OnlineResultsSource source,
  MatchHistoryStore store, {
  int limit = 50,
  void Function(OnlineResult result)? onNew,
}) async {
  try {
    final known = await store.knownOnlineIds();
    final results = await source.fetchRecent(limit, skip: known.contains);
    if (results == null) return 0;
    var added = 0;
    for (final r in results) {
      final isNew = await store.recordOnce(
        MatchSummary(
          matchId: r.matchId,
          completedAt: r.completedAt,
          variant: r.variant,
          timeControl: TimeControl.fromTurnSeconds(r.turnSeconds),
          bot: null,
          outcome: r.outcome,
          moveCount: r.moveCount,
          online: true,
        ),
      );
      if (!isNew) continue;
      added++;
      onNew?.call(r);
    }
    return added;
  } on Object {
    return 0;
  }
}
