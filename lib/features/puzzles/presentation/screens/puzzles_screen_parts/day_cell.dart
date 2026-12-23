part of '../puzzles_screen.dart';

/// One day: a tick when solved, a bulb when a hint was used, else its number. Today is filled until it is done. Days
/// without a puzzle to play are faint and cannot be tapped.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required PuzzleDayResult this.result,
    required this.isToday,
    required VoidCallback this.onTap,
  });

  const _DayCell.unavailable({required this.day}) : result = null, isToday = false, onTap = null;

  final DateTime day;
  final PuzzleDayResult? result;
  final bool isToday;
  final VoidCallback? onTap;

  static const _disc = AppSpacing.s36;

  @override
  Widget build(BuildContext context) {
    final result = this.result;
    final waiting = isToday && result == PuzzleDayResult.open;
    Widget number(Color color) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '${day.day}',
        style: AppTypography.style(AppTypography.body, weight: FontWeight.w700, color: color),
      ),
    );

    final disc = Container(
      width: _disc,
      height: _disc,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: waiting ? AppTheme.yellow : _resultFill(result),
        border: waiting || result == null || result == PuzzleDayResult.solved
            ? null
            : Border.all(color: _resultRing(result), width: 2),
      ),
      child: switch (result) {
        PuzzleDayResult.solved => const Icon(Icons.check_rounded, color: AppTheme.ink, size: AppSpacing.s24),
        PuzzleDayResult.hinted => const Icon(Icons.lightbulb_rounded, color: AppTheme.yellow, size: AppSpacing.s20),
        PuzzleDayResult.open => number(waiting ? AppTheme.ink : Colors.white),
        null => number(AppTheme.muted.withValues(alpha: 0.45)),
      },
    );
    final cell = SizedBox(
      height: AppSpacing.s48,
      child: Center(child: disc),
    );
    if (result == null) return ExcludeSemantics(child: cell);

    final l10n = context.l10n;
    final date = DateFormat.MMMMd(Localizations.localeOf(context).toLanguageTag()).format(day);
    return Semantics(
      button: true,
      label: [if (isToday) l10n.puzzleToday, date, _resultLabel(l10n, result)].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: cell),
    );
  }
}

Color _resultFill(PuzzleDayResult? result) =>
    result == PuzzleDayResult.solved ? AppTheme.teal : AppTheme.card.withValues(alpha: 0);

Color _resultRing(PuzzleDayResult result) => switch (result) {
  PuzzleDayResult.solved => AppTheme.teal,
  PuzzleDayResult.hinted => AppTheme.yellow,
  PuzzleDayResult.open => AppTheme.muted,
};

String _resultLabel(AppLocalizations l10n, PuzzleDayResult result) => switch (result) {
  PuzzleDayResult.solved => l10n.puzzleSolvedTag,
  PuzzleDayResult.hinted => l10n.puzzleDayHint,
  PuzzleDayResult.open => l10n.puzzleDayOpen,
};
