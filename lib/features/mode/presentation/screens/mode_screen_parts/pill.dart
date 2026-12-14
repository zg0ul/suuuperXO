part of '../mode_screen.dart';

class _Pill extends StatelessWidget {
  final String label;
  final Color fill;
  final Color text;

  const _Pill({required this.label, required this.fill, required this.text});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppSpacing.s12),
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s2),
        child: Text(
          label,
          style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w700, color: text),
        ),
      ),
    );
  }
}
