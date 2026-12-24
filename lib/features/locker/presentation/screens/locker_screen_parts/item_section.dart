part of '../locker_screen.dart';

/// A heading over rows of three items. Rows are built as they scroll into view.
class _ItemSection extends StatelessWidget {
  const _ItemSection({required this.title, required this.entries, required this.shownId, required this.onTap});

  final String title;
  final List<_Entry> entries;

  /// The item the preview is showing.
  final String shownId;
  final ValueChanged<_Entry> onTap;

  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.none),
      sliver: SliverList.separated(
        itemCount: 1 + (entries.length / _columns).ceil(),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s10),
        itemBuilder: (_, index) {
          if (index == 0) {
            return Semantics(
              header: true,
              child: Text(
                title.toUpperCase(),
                style: AppTypography.style(
                  AppTypography.label,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                  letterSpacing: AppTypography.tabTracking,
                ),
              ),
            );
          }
          final start = (index - 1) * _columns;
          return Row(
            spacing: AppSpacing.s10,
            children: [
              for (var i = start; i < start + _columns; i++)
                Expanded(
                  child: i < entries.length
                      ? _ItemTile(
                          item: entries[i].item,
                          status: entries[i].status,
                          shown: entries[i].item.id == shownId,
                          onTap: () => onTap(entries[i]),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          );
        },
      ),
    );
  }
}
