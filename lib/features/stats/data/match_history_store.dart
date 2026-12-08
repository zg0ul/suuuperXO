import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// Newest-first JSON list of finished local games, capped at [maxMatches].
class MatchHistoryStore {
  static const key = 'match_history_v1';
  static const maxMatches = 100;

  Future<List<MatchSummary>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      return [for (final e in jsonDecode(raw) as List) MatchSummary.fromJson((e as Map).cast<String, Object?>())];
    } on Object {
      return []; // ponytail: a corrupt list is dropped rather than crashing Stats
    }
  }

  /// Inserts [summary], replacing any existing entry with the same matchId.
  Future<void> record(MatchSummary summary) => _serial(() async {
    final list = await load()
      ..removeWhere((m) => m.matchId == summary.matchId)
      ..insert(0, summary);
    await _save(list.take(maxMatches).toList());
  });

  /// Inserts [summary] unless its matchId is already stored, so re-observing a finished match keeps its date and position.
  /// Returns true only when the summary was newly inserted.
  Future<bool> recordOnce(MatchSummary summary) => _serial(() async {
    final list = await load();
    if (list.any((m) => m.matchId == summary.matchId)) return false;
    await _save((list..insert(0, summary)).take(maxMatches).toList());
    return true;
  });

  Future<void> remove(String matchId) => _serial(() async {
    final list = await load();
    if (list.any((m) => m.matchId == matchId)) {
      await _save(list.where((m) => m.matchId != matchId).toList());
    }
  });

  // Read-modify-write must not interleave (e.g. a record then an undo's remove).
  static Future<void> _tail = Future.value();
  static Future<T> _serial<T>(Future<T> Function() op) {
    final run = _tail.then((_) => op());
    _tail = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _save(List<MatchSummary> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode([for (final m in list) m.toJson()]));
  }
}
