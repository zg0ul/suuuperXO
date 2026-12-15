part of '../store_section.dart';

/// The pack's items, drawn like they are in the Locker. An id the catalog does not know yet gets a plain star, so
/// the strip is always complete and never shows a gap.
class _PackPreview extends StatelessWidget {
  const _PackPreview();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s4,
      children: [
        for (final id in supporterPackItemIds)
          DecoratedBox(
            decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppSpacing.s14)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: SizedBox.square(
                dimension: AppSpacing.s40,
                child: Center(
                  child: switch (cosmeticById(id)) {
                    final item? => FittedBox(
                      child: LockerItemArt(item: item, size: AppSpacing.s40),
                    ),
                    null => const Icon(Icons.star_rounded, color: AppTheme.yellow, size: AppSpacing.s28),
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
