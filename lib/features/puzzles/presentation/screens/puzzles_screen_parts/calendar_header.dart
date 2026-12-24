part of '../puzzles_screen.dart';

/// The month, with arrows when there is somewhere to go, and the streak.
class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.month,
    required this.showYear,
    required this.streak,
    required this.onEarlier,
    required this.onLater,
  });

  final DateTime month;
  final bool showYear;
  final int streak;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final name = (showYear ? DateFormat.yMMMM(locale) : DateFormat.MMMM(locale)).format(month);
    final arrows = onEarlier != null || onLater != null;

    Widget arrow(IconData icon, String tooltip, VoidCallback? onPressed) => IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      color: AppTheme.textPrimary,
      disabledColor: AppTheme.disabledFill,
      icon: Icon(icon, size: AppSpacing.s28),
    );

    return Padding(
      padding: EdgeInsetsDirectional.only(start: arrows ? AppSpacing.none : AppSpacing.s14, end: AppSpacing.s14),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                if (arrows) arrow(Icons.chevron_left_rounded, words.previousMonthTooltip, onEarlier),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name,
                      style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
                if (arrows) arrow(Icons.chevron_right_rounded, words.nextMonthTooltip, onLater),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s4,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: streak > 0 ? AppTheme.yellow : AppTheme.muted,
                      size: AppSpacing.s24,
                    ),
                    Text(
                      context.l10n.puzzleStreak(streak),
                      style: AppTypography.style(
                        AppTypography.bodyLarge,
                        weight: FontWeight.w700,
                        color: streak > 0 ? AppTheme.yellow : AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
