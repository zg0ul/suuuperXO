part of '../locker_item_screen.dart';

class _ItemHeader extends StatelessWidget {
  const _ItemHeader({required this.item, required this.status});

  static const _maxTextScale = 1.3;

  final CosmeticDefinition item;
  final LockerStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The header cannot scroll, so very large text would push the page off a small screen.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s12, AppSpacing.s20, AppSpacing.s8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StickerIconButton(
              icon: Icons.chevron_left_rounded,
              iconSize: AppSpacing.s32,
              label: l10n.lockerBack,
              onTap: () => context.canPop() ? context.pop() : context.go('/locker'),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name(l10n),
                    style: AppTypography.style(
                      AppTypography.headlineLarge,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  LockerStatusTags(item: item, status: status, alignment: WrapAlignment.start),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s10),
            const CoinPill(),
          ],
        ),
      ),
    );
  }
}
