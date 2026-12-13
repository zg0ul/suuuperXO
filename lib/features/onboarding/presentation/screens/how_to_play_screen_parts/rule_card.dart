part of '../how_to_play_screen.dart';

/// One rule: a numbered title, a sentence, and a still board that shows it.
class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.number, required this.title, required this.body, required this.diagram});

  final int number;
  final String title;
  final String body;
  final Widget diagram;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s14),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(AppSticker.radiusSm),
          border: Border.all(color: AppTheme.ink, width: AppSticker.border),
          boxShadow: const [BoxShadow(color: AppTheme.ink, offset: Offset(0, AppSticker.shadowSm))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: AppSpacing.s28,
                  height: AppSpacing.s28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.ink, width: 2),
                  ),
                  child: Text(
                    '$number',
                    style: AppTypography.style(AppTypography.body, weight: FontWeight.w700, color: AppTheme.ink),
                  ),
                ),
                const SizedBox(width: AppSpacing.s10),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.style(AppTypography.title, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            Text(
              body,
              style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
            ),
            const SizedBox(height: AppSpacing.s12),
            Center(child: diagram),
          ],
        ),
      ),
    );
  }
}
