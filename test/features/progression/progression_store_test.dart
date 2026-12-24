import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/progression/data/progression_store.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';

Future<ProgressionStore> _store([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return ProgressionStore(await SharedPreferences.getInstance());
}

void main() {
  test('round-trips everything it keeps', () async {
    final store = await _store();
    final at = DateTime(2026, 12, 15, 10);
    await store.save(
      ProgressionState(
        xp: 345,
        coins: 77,
        wins: 3,
        puzzles: 2,
        achievements: const {'first_victory': RewardTrust.verifiedOnline},
        purchased: const {'board.obsidian_gold'},
        matches: [LedgerEntry(id: 'match:a', at: at, trust: RewardTrust.offline, paidCoins: true)],
        puzzleDays: const {'2026-12-14'},
      ),
    );
    final back = store.load();
    expect((back.xp, back.coins, back.wins, back.puzzles), (345, 77, 3, 2));
    expect(back.achievements, {'first_victory': RewardTrust.verifiedOnline});
    expect(back.purchased, {'board.obsidian_gold'});
    expect(back.matches.single.id, 'match:a');
    expect(back.matches.single.at, at);
    expect(back.matches.single.paidCoins, isTrue);
    expect(back.puzzleDays, {'2026-12-14'});
  });

  test('nothing stored, or unreadable JSON, is a fresh start', () async {
    expect((await _store()).load().xp, 0);
    expect((await _store({ProgressionStore.key: '{nope'})).load().coins, 0);
    expect((await _store({ProgressionStore.key: 42})).load().coins, 0);
  });

  test('survives corrupt entries one field at a time', () async {
    final store = await _store({
      ProgressionStore.key: jsonEncode({
        'xp': 120,
        'coins': -5,
        'wins': 'many',
        'achievements': {'first_victory': 'offline', 'flawless': 'forged', '7': 3},
        'purchased': ['board.obsidian_gold', 3, null],
        'matches': [
          {'id': 'match:ok', 'at': 1, 'trust': 'offline', 'coins': true},
          {'id': 'match:bad', 'at': 'yesterday', 'trust': 'offline'},
          'junk',
        ],
        'puzzleDays': ['2026-12-14', 'someday', 5],
      }),
    });
    final s = store.load();
    expect((s.xp, s.coins, s.wins), (120, 0, 0));
    expect(s.achievements, {'first_victory': RewardTrust.offline});
    expect(s.purchased, {'board.obsidian_gold'});
    expect(s.matches.map((m) => m.id), ['match:ok']);
    expect(s.puzzleDays, {'2026-12-14'});
  });
}
