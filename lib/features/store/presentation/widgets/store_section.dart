import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/features/store/application/purchase_controller.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/presentation/restore_feedback.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'store_section_parts/note.dart';
part 'store_section_parts/pack_preview.dart';
part 'store_section_parts/product_card.dart';
part 'store_section_parts/unavailable_line.dart';

/// The things money can buy: Remove ads and the Supporter Pack, each with the store's own price, and a way to restore
/// earlier purchases. Hidden when this build has no store; never shown during a match.
class StoreSection extends HookConsumerWidget {
  const StoreSection({super.key, this.products = StoreProduct.values, this.showHeading = true});

  final List<StoreProduct> products;
  final bool showHeading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final available = ref.watch(storeAvailableProvider);
    final busy = ref.watch(purchaseControllerProvider.select((s) => s.busy));
    useEffect(() {
      if (available) ref.read(purchaseControllerProvider.notifier).viewed();
      return null;
    }, [available]);
    if (!available) return const SizedBox.shrink();

    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeading) ...[
          Text(
            l10n.storeSectionTitle,
            style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        for (final product in products) ...[_ProductCard(product: product), const SizedBox(height: AppSpacing.s12)],
        Center(
          child: TextButton(
            onPressed: busy ? null : () => restorePurchases(context, ref),
            child: Text(
              l10n.storeRestore,
              style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w600, color: AppTheme.muted),
            ),
          ),
        ),
      ],
    );
  }
}
