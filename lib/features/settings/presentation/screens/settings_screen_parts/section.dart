part of '../settings_screen.dart';

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8, top: AppSpacing.s8),
          child: Text(
            title,
            style: AppTypography.style(
              AppTypography.label,
              weight: FontWeight.w600,
              color: AppTheme.muted,
              letterSpacing: AppTypography.tabTracking,
            ),
          ),
        ),
        StickerCard(
          radius: AppSpacing.s24,
          depth: AppSpacing.s6,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(height: AppSpacing.s2, thickness: AppSpacing.s2, color: AppTheme.ink),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
