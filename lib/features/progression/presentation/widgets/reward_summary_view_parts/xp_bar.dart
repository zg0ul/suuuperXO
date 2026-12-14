part of '../reward_summary_view.dart';

/// A plain level bar driven frame by frame by the summary's animation, so it can wrap round on a level-up.
class _XpBar extends StatelessWidget {
  const _XpBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) => Container(
    height: AppSpacing.s12,
    decoration: BoxDecoration(
      color: AppTheme.ink,
      borderRadius: BorderRadius.circular(AppSpacing.s12),
      border: Border.all(color: AppTheme.ink, width: AppSticker.border),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.s12),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          child: const DecoratedBox(
            decoration: BoxDecoration(color: AppTheme.yellow),
            child: SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}
