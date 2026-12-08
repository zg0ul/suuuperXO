part of '../tutorial_screen.dart';

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.tutorialProgressSemantics(current + 1, tutorialSteps),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < tutorialSteps; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              width: i == current ? AppSpacing.s24 : AppSpacing.s10,
              height: AppSpacing.s10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.s6),
                color: i == current ? AppTheme.yellow : AppTheme.cardRaised,
              ),
            ),
        ],
      ),
    );
  }
}
