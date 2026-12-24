part of '../reward_summary_view.dart';

/// One extra line under the XP bar: a level-up, an achievement, an unlocked item or a note.
class _RewardLine extends StatelessWidget {
  const _RewardLine({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s8),
    child: Row(
      children: [
        Icon(icon, color: color, size: AppSpacing.s18),
        const SizedBox(width: AppSpacing.s6),
        Expanded(
          child: Text(
            text,
            style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w700, color: color),
          ),
        ),
      ],
    ),
  );
}
