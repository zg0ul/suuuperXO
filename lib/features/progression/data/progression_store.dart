import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';

/// XP, coins, achievements, purchases and the reward ledger, as one JSON value on the phone, so a reward or a purchase
/// is written in one step. Nothing here leaves the device.
class ProgressionStore {
  ProgressionStore(this._prefs);

  static const key = 'progression_v1';

  final SharedPreferences _prefs;

  /// Unreadable parts fall back to their empty value one field at a time: a bad ledger entry is skipped, not the
  /// whole progress.
  ProgressionState load() {
    final Object? raw;
    try {
      raw = _prefs.get(key);
    } on Object {
      return ProgressionState.empty;
    }
    if (raw is! String) return ProgressionState.empty;
    final Map<String, Object?> json;
    try {
      json = (jsonDecode(raw) as Map).cast<String, Object?>();
    } on Object {
      return ProgressionState.empty;
    }
    int count(String field) => switch (json[field]) {
      final int n when n >= 0 => n,
      _ => 0,
    };
    return ProgressionState(
      xp: count('xp'),
      coins: count('coins'),
      wins: count('wins'),
      puzzles: count('puzzles'),
      achievements: {
        if (json['achievements'] case final Map<Object?, Object?> map)
          for (final e in map.entries)
            if (e.key case final String id) id: ?RewardTrust.fromWire(e.value),
      },
      purchased: {
        if (json['purchased'] case final List<Object?> list)
          for (final id in list)
            if (id is String) id,
      },
      matches: [
        if (json['matches'] case final List<Object?> list)
          for (final e in list) ?_entry(e),
      ],
      puzzleDays: {
        if (json['puzzleDays'] case final List<Object?> list)
          for (final day in list)
            if (day is String && DateTime.tryParse(day) != null) day,
      },
    );
  }

  Future<void> save(ProgressionState state) => _prefs.setString(
    key,
    jsonEncode({
      'v': 1,
      'xp': state.xp,
      'coins': state.coins,
      'wins': state.wins,
      'puzzles': state.puzzles,
      'achievements': {for (final e in state.achievements.entries) e.key: e.value.wire},
      'purchased': state.purchased.toList(),
      'matches': [
        for (final m in state.matches)
          {'id': m.id, 'at': m.at.millisecondsSinceEpoch, 'trust': m.trust.wire, 'coins': m.paidCoins},
      ],
      'puzzleDays': (state.puzzleDays.toList()..sort()),
    }),
  );

  static LedgerEntry? _entry(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final at = raw['at'];
    final trust = RewardTrust.fromWire(raw['trust']);
    if (id is! String || at is! int || trust == null) return null;
    return LedgerEntry(
      id: id,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      trust: trust,
      paidCoins: raw['coins'] == true,
    );
  }
}
