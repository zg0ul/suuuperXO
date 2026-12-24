part of '../mode_screen.dart';

class _TimerOption extends StatelessWidget {
  const _TimerOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StickerCard(
      color: selected ? AppTheme.yellow : AppTheme.card,
      radius: AppSpacing.s18,
      depth: AppSpacing.s4,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.style(
                AppTypography.bodyLarge,
                weight: FontWeight.w700,
                color: selected ? AppTheme.ink : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s6),
          _SelectionMark(selected: selected, accent: AppTheme.yellow),
        ],
      ),
    );
  }
}
