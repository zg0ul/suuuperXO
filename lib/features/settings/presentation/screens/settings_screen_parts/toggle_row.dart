part of '../settings_screen.dart';

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      // One node: the label plus an on/off state, so screen readers read "Haptics, on".
      child: MergeSemantics(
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
              const SizedBox(width: AppSpacing.s12),
              StickerToggle(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
