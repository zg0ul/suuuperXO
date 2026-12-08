import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';

/// Selectable tab/filter chip: yellow when selected, raised-card grey otherwise.
class TabChip extends StatelessWidget {
  const TabChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: AppSpacing.s40),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s8),
          decoration: BoxDecoration(
            color: selected ? AppTheme.yellow : AppTheme.cardRaised,
            borderRadius: BorderRadius.circular(AppSpacing.s20),
            border: Border.all(color: selected ? AppTheme.ink : Colors.transparent, width: 2),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AppTypography.style(
                AppTypography.bodyLarge,
                weight: FontWeight.w600,
                color: selected ? AppTheme.ink : AppTheme.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
