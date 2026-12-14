/// [moment]'s calendar day, at midnight.
DateTime calendarDay(DateTime moment) => DateTime(moment.year, moment.month, moment.day);

/// Days in a row with a solved puzzle, ending today, or yesterday while today's is still open.
int puzzleStreak(Set<DateTime> solvedDays, DateTime today) {
  final days = {for (final d in solvedDays) calendarDay(d)};
  var day = calendarDay(today);
  if (!days.contains(day)) day = _previous(day);
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = _previous(day);
  }
  return streak;
}

// Calendar arithmetic, not 24-hour steps, so a daylight-saving change never skips or repeats a day.
DateTime _previous(DateTime d) => DateTime(d.year, d.month, d.day - 1);
