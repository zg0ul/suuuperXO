import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

final matchHistoryStoreProvider = Provider<MatchHistoryStore>((ref) => MatchHistoryStore());

final matchHistoryProvider = FutureProvider.autoDispose<List<MatchSummary>>(
  (ref) => ref.watch(matchHistoryStoreProvider).load(),
);
