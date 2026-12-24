part of '../locker_screen.dart';

/// The four categories in one bar, so none hides past the edge of the screen.
class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.selected, required this.onSelected});

  final LockerTab selected;
  final ValueChanged<LockerTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160);
    return DecoratedBox(
      decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppSticker.radiusSm)),
      child: Row(
        children: [
          for (final tab in LockerTab.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: tab == selected,
                label: tab.label(l10n),
                excludeSemantics: true,
                onTap: () => onSelected(tab),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(tab),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOut,
                    height: AppSpacing.s48,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                    decoration: BoxDecoration(
                      color: tab == selected ? AppTheme.yellow : AppTheme.yellow.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(AppSticker.radiusSm),
                      border: Border.all(
                        color: tab == selected ? AppTheme.ink : AppTheme.ink.withValues(alpha: 0),
                        width: AppSticker.border,
                      ),
                    ),
                    child: Center(
                      // Long translations and large text shrink instead of wrapping.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tab.label(l10n),
                          maxLines: 1,
                          style: AppTypography.style(
                            AppTypography.body,
                            weight: FontWeight.w600,
                            color: tab == selected ? AppTheme.ink : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
