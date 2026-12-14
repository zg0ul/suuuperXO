part of '../settings_screen.dart';

/// A row that opens another screen.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
