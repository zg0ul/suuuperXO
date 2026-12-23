import 'package:shared_preferences/shared_preferences.dart';

/// The days whose puzzle the player solved without help, and the days they took a hint, kept on the phone only.
class PuzzleProgressStore {
  PuzzleProgressStore(this._prefs);

  static const solvedKey = 'puzzles.solved_v1';
  static const lateKey = 'puzzles.late_v1';
  static const hintedKey = 'puzzles.hinted_v1';

  final SharedPreferences _prefs;

  Set<DateTime> solvedDays() => _days(solvedKey);

  /// The solved days whose puzzle was solved after its own day. Days saved before this list existed count as on time.
  Set<DateTime> lateDays() => _days(lateKey);

  /// Days a hint was shown. Such a day is never marked solved afterwards, however often it is reopened.
  Set<DateTime> hintedDays() => _days(hintedKey);

  /// Does nothing for a day with a hint. A day solved before any hint stays solved.
  Future<void> markSolved(DateTime day, {bool late = false}) async {
    if (hintedDays().contains(_date(day))) return;
    // First, so an app killed between the two writes never leaves a late day counting toward the streak.
    if (late) await _add(lateKey, day);
    await _add(solvedKey, day);
  }

  Future<void> markHinted(DateTime day) => _add(hintedKey, day);

  Set<DateTime> _days(String key) {
    final raw = _prefs.get(key);
    if (raw is! List) return {};
    final days = <DateTime>{};
    for (final s in raw) {
      final d = s is String ? DateTime.tryParse(s) : null;
      if (d != null) days.add(_date(d));
    }
    return days;
  }

  Future<void> _add(String key, DateTime day) async {
    final days = _days(key)..add(_date(day));
    final sorted = days.toList()..sort();
    await _prefs.setStringList(key, [for (final d in sorted) _iso(d)]);
  }

  static DateTime _date(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
