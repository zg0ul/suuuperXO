import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/presentation/widgets/store_section.dart';

/// The Supporter Pack offer on its own, for a locked pack item. Opened from the item, never during a match.
class PackOfferSheet extends StatelessWidget {
  const PackOfferSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(AppSpacing.s16),
        child: StoreSection(products: [StoreProduct.supporterPack], showHeading: false),
      ),
    );
  }
}

void showPackOffer(BuildContext context) => unawaited(
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.canvas,
    isScrollControlled: true,
    // Stops below the ad banner, however tall it gets.
    useSafeArea: true,
    builder: (_) => const PackOfferSheet(),
  ),
);
