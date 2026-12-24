part of '../puzzles_screen.dart';

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.result});

  final PuzzleDayResult result;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s6,
      children: [
        Container(
          width: AppSpacing.s14,
          height: AppSpacing.s14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _resultFill(result),
            border: Border.all(color: _resultRing(result), width: 2),
          ),
        ),
        Text(
          _resultLabel(context.l10n, result),
          style: AppTypography.style(AppTypography.label, color: AppTheme.muted),
        ),
      ],
    );
  }
}
