import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';

/// JSON list of finished games ordered by completion time (newest first), capped at [maxMatches].
class MatchHistoryStore {
  static const key = 'match_history_v1';
  static const maxMatches = 100;

  /// Online match ids ever recorded, kept apart from the display cap so an evicted match is never re-synced.
  static const seenKey = 'match_history_online_ids_v1';
  static const maxSeenIds = 500;

  Future<List<MatchSummary>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final List<Object?> entries;
    try {
      entries = jsonDecode(raw) as List<Object?>;
    } on Object {
      return []; // ponytail: a corrupt list is dropped rather than crashing Stats
    }
    // One entry this build cannot read (a newer app's variant, say) is skipped, not the whole history.
    return [for (final e in entries) ?_read(e)];
  }

  static MatchSummary? _read(Object? entry) {
    try {
      return MatchSummary.fromJson((entry! as Map).cast<String, Object?>());
    } on Object {
      return null;
    }
  }

  /// Inserts [summary], replacing any existing entry with the same matchId.
  Future<void> record(MatchSummary summary) => _serial(() async {
    final list = await load()
      ..removeWhere((m) => m.matchId == summary.matchId);
    await _save(_insertByDate(list, summary));
    if (summary.online) await _markSeen(summary.matchId);
  });

  /// Inserts [summary] unless its matchId is already stored, so re-observing a finished match keeps its date and position.
  /// Returns true only when the summary was newly inserted.
  Future<bool> recordOnce(MatchSummary summary) => _serial(() async {
    final list = await load();
    if (list.any((m) => m.matchId == summary.matchId)) return false;
    if (summary.online && (await _seen()).contains(summary.matchId)) return false;
    await _save(_insertByDate(list, summary));
    if (summary.online) await _markSeen(summary.matchId);
    return true;
  });

  /// Ids of online matches already stored or ever recorded (so evicted ones stay known).
  Future<Set<String>> knownOnlineIds() async => {
    for (final m in await load())
      if (m.online) m.matchId,
    ...await _seen(),
  };

  Future<void> remove(String matchId) => _serial(() async {
    final list = await load();
    if (list.any((m) => m.matchId == matchId)) {
      await _save(list.where((m) => m.matchId != matchId).toList());
    }
  });

  // Before the first entry that is not newer, so equal dates keep newest-recorded first.
  static List<MatchSummary> _insertByDate(List<MatchSummary> list, MatchSummary summary) {
    final at = list.indexWhere((m) => !m.completedAt.isAfter(summary.completedAt));
    list.insert(at < 0 ? list.length : at, summary);
    return list.take(maxMatches).toList();
  }

  Future<List<String>> _seen() async => (await SharedPreferences.getInstance()).getStringList(seenKey) ?? const [];

  Future<void> _markSeen(String matchId) async {
    final ids = [...await _seen(), matchId];
    await (await SharedPreferences.getInstance()).setStringList(
      seenKey,
      ids.skip(max(0, ids.length - maxSeenIds)).toList(),
    );
  }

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
