part of '../puzzle_screen.dart';

/// The goal, between arrows to the day before and after. A null callback hides that arrow's action.
class _DayStepper extends StatelessWidget {
  const _DayStepper({required this.label, required this.onEarlier, required this.onLater});

  final String label;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.puzzlePrevious,
            onPressed: onEarlier,
            color: AppTheme.textPrimary,
            disabledColor: AppTheme.disabledFill,
            icon: const Icon(Icons.chevron_left_rounded, size: AppSpacing.s32),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w700, color: AppTheme.yellow),
            ),
          ),
          IconButton(
            tooltip: l10n.puzzleNext,
            onPressed: onLater,
            color: AppTheme.textPrimary,
            disabledColor: AppTheme.disabledFill,
            icon: const Icon(Icons.chevron_right_rounded, size: AppSpacing.s32),
          ),
        ],
      ),
    );
  }
}
