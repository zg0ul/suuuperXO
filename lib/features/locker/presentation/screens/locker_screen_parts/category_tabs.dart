part of '../locker_screen.dart';

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.selected, required this.onSelected});

  final LockerTab selected;
  final ValueChanged<LockerTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final tab in LockerTab.values) ...[
            TabChip(label: tab.label(l10n), selected: tab == selected, onTap: () => onSelected(tab)),
            if (tab != LockerTab.values.last) const SizedBox(width: AppSpacing.s8),
          ],
        ],
      ),
    );
  }
}
