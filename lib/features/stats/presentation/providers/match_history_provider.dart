import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/rooms/data/firebase_results_source.dart';
import 'package:suuuperxo/features/stats/application/online_results_sync.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

final matchHistoryStoreProvider = Provider<MatchHistoryStore>((ref) => MatchHistoryStore());

final matchHistoryProvider = FutureProvider.autoDispose<List<MatchSummary>>(
  (ref) => ref.watch(matchHistoryStoreProvider).load(),
);

/// Finished games Stats counts (bot and online); 0 until the history has loaded.
final matchesCompletedProvider = Provider<int>((ref) => ref.watch(matchHistoryProvider).value?.length ?? 0);

final onlineResultsSourceProvider = Provider<OnlineResultsSource>((ref) => FirebaseResultsSource());

/// Pulls server-recorded online results into Stats, refreshing the list when any were new. A result the room screen
/// never saw finish (the app was closed) is paid here; one it did see is already in the reward ledger.
final onlineResultsSyncProvider = FutureProvider.autoDispose<void>((ref) async {
  final progression = ref.read(progressionProvider.notifier);
  final added = await syncOnlineResults(
    ref.watch(onlineResultsSourceProvider),
    ref.watch(matchHistoryStoreProvider),
    onNew: (result) => progression.recordOnlineResult(result),
  );
  if (added > 0 && ref.mounted) ref.invalidate(matchHistoryProvider);
});
