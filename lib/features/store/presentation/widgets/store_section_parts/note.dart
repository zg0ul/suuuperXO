part of '../store_section.dart';

/// An icon and a short line in place of the Buy button.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: AppSpacing.s24),
        const SizedBox(width: AppSpacing.s8),
        Expanded(
          child: Text(
            text,
            style: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w600, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
