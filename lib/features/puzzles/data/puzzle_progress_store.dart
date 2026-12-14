import 'package:shared_preferences/shared_preferences.dart';

/// The days whose puzzle the player solved without help, kept on the phone only.
class PuzzleProgressStore {
  PuzzleProgressStore(this._prefs);

  static const solvedKey = 'puzzles.solved_v1';

  final SharedPreferences _prefs;

  Set<DateTime> solvedDays() {
    final raw = _prefs.get(solvedKey);
    if (raw is! List) return {};
    final days = <DateTime>{};
    for (final s in raw) {
      final d = s is String ? DateTime.tryParse(s) : null;
      if (d != null) days.add(DateTime(d.year, d.month, d.day));
    }
    return days;
  }

  Future<void> markSolved(DateTime day) async {
    final days = solvedDays()..add(DateTime(day.year, day.month, day.day));
    final sorted = days.toList()..sort();
    await _prefs.setStringList(solvedKey, [for (final d in sorted) _iso(d)]);
  }

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
