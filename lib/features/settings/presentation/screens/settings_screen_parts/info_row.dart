part of '../settings_screen.dart';

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
          Text(value, style: AppTypography.style(AppTypography.body, color: AppTheme.muted)),
        ],
      ),
    );
  }
}
