part of '../store_section.dart';

/// One product: what it is, what it includes, and (depending on the player) its price and Buy button, a waiting
/// note, or thanks. The price always comes from the store: without one there is no button.
class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product});

  final StoreProduct product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isPack = product == StoreProduct.supporterPack;
    final owned = ref.watch(storeEntitlementsProvider).contains(product.entitlement);
    final purchase = ref.watch(purchaseControllerProvider);
    final offers = ref.watch(storeOffersProvider);
    final price = offers.value?.where((o) => o.product == product).firstOrNull?.priceString;

    // Ask to Buy never reports a decline, so the waiting note sits above a Buy button that still works.
    final waiting = !owned && purchase.pending.contains(product);
    final Widget action;
    if (owned) {
      action = _Note(
        icon: Icons.check_circle_rounded,
        color: AppTheme.teal,
        text: isPack ? l10n.storeThanksSupporter : l10n.storeAdsRemoved,
      );
    } else if (price != null) {
      final buying = purchase.buying == product;
      action = StickerButton(
        label: buying ? l10n.storeBuying : l10n.storeBuyFor(price),
        size: StickerSize.medium,
        onPressed: purchase.busy ? null : () => ref.read(purchaseControllerProvider.notifier).buy(product),
      );
    } else if (offers.isLoading) {
      action = const SizedBox.square(
        dimension: AppSpacing.s24,
        child: CircularProgressIndicator(strokeWidth: AppSpacing.s2, color: AppTheme.muted),
      );
    } else {
      action = const _UnavailableLine();
    }

    return StickerCard(
      color: AppTheme.cardRaised,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isPack ? l10n.storeSupporterTitle : l10n.storeRemoveAdsTitle,
              style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              isPack ? l10n.storeSupporterBody : l10n.storeRemoveAdsBody,
              style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.muted),
            ),
            if (isPack) ...[const SizedBox(height: AppSpacing.s12), const _PackPreview()],
            const SizedBox(height: AppSpacing.s16),
            if (waiting) ...[
              _Note(icon: Icons.hourglass_top_rounded, color: AppTheme.yellow, text: l10n.storeWaitingApproval),
              const SizedBox(height: AppSpacing.s8),
            ],
            action,
            if (purchase.failed == product) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(
                l10n.storePurchaseFailed,
                style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.pink),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
