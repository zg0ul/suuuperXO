part of '../puzzles_screen.dart';

/// One month of puzzles, a week per row. Arrows appear only when there is an earlier or later month to see.
class _PuzzleCalendar extends HookConsumerWidget {
  const _PuzzleCalendar();

  static const _week = DateTime.daysPerWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(puzzleTodayProvider);
    final progress = ref.watch(puzzleProgressProvider);
    // Months back from this one, so the calendar moves on by itself when a new month starts.
    final back = useState(0);
    final month = DateTime(today.year, today.month - back.value);
    final firstMonth = DateTime(firstPuzzleDay.year, firstPuzzleDay.month);

    void turn(int months) {
      ref.read(hapticsProvider).select();
      back.value += months;
    }

    final words = MaterialLocalizations.of(context);
    // Both count from Sunday = 0.
    final firstWeekday = words.firstDayOfWeekIndex;
    final blanks = (month.weekday - firstWeekday) % _week;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final muted = AppTypography.style(AppTypography.label, weight: FontWeight.w600, color: AppTheme.muted);

    Widget cell(int slot) {
      final number = slot - blanks + 1;
      if (number < 1 || number > daysInMonth) return const SizedBox();
      final day = DateTime(month.year, month.month, number);
      if (day.isBefore(firstPuzzleDay) || day.isAfter(today)) return _DayCell.unavailable(day: day);
      return _DayCell(
        day: day,
        result: progress.resultOf(day),
        isToday: day == today,
        onTap: () => unawaited(context.push<void>(PuzzleRoute.path, extra: day)),
      );
    }

    return StickerCard(
      radius: AppSpacing.s24,
      depth: AppSpacing.s6,
      // Tight at the sides, so a day is a 48-wide target on a 390-wide phone.
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s12),
      child: Column(
        children: [
          _CalendarHeader(
            month: month,
            showYear: month.year != today.year,
            streak: ref.watch(puzzleStreakProvider),
            onEarlier: month.isAfter(firstMonth) ? () => turn(1) : null,
            onLater: back.value > 0 ? () => turn(-1) : null,
          ),
          const SizedBox(height: AppSpacing.s8),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < _week; i++)
                  Expanded(
                    child: Text(
                      words.narrowWeekdays[(firstWeekday + i) % _week],
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                  ),
              ],
            ),
          ),
          for (var start = 0; start < blanks + daysInMonth; start += _week)
            Row(children: [for (var i = 0; i < _week; i++) Expanded(child: cell(start + i))]),
          const SizedBox(height: AppSpacing.s12),
          ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s16,
              runSpacing: AppSpacing.s4,
              children: [for (final result in PuzzleDayResult.values) _LegendItem(result: result)],
            ),
          ),
          const SizedBox(height: AppSpacing.s10),
          Text(
            l10n.puzzlePlayPast,
            textAlign: TextAlign.center,
            style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
