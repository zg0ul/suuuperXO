part of '../locker_screen.dart';

typedef _Entry = ({CosmeticDefinition item, LockerStatus status});

/// Two cards per row, each row as tall as its taller card, so large text never overflows a fixed cell height.
class _ItemGrid extends StatelessWidget {
  const _ItemGrid({required this.entries});

  final List<_Entry> entries;

  static const _columns = 2;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var start = 0; start < entries.length; start += _columns) ...[
          if (start > 0) const SizedBox(height: AppSpacing.s12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = start; i < start + _columns; i++) ...[
                  if (i > start) const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: i < entries.length
                        ? LockerItemCard(item: entries[i].item, status: entries[i].status)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
