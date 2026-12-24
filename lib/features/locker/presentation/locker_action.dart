import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_amount.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/presentation/widgets/pack_offer_sheet.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

/// Equips [item] if the player owns it, and says so with a tap of haptics.
void equipLockerItem(WidgetRef ref, CosmeticDefinition item) {
  if (ref.read(loadoutProvider.notifier).equip(item.id, category: item.category)) ref.read(hapticsProvider).capture();
}

/// The one button for an item: equip it, buy it, or see the pack it comes in. Null when it is already equipped or only
/// playing unlocks it. The Locker's preview and the item's own page both use it.
StickerButton? lockerAction(
  BuildContext context,
  WidgetRef ref,
  CosmeticDefinition item,
  LockerStatus status, {
  StickerSize size = StickerSize.large,
  String? packLabel,
}) {
  final l10n = context.l10n;
  final unlock = item.unlock;
  if (status == LockerStatus.owned) {
    return StickerButton(label: l10n.lockerEquip, size: size, onPressed: () => equipLockerItem(ref, item));
  }
  if (status == LockerStatus.equipped || item.availability != Availability.available) return null;
  if (unlock is Coins) {
    final affordable = ref.watch(coinBalanceProvider) >= unlock.price;
    return StickerButton(
      label: l10n.lockerBuyFor,
      size: size,
      trailing: CoinAmount(
        amount: unlock.price,
        iconSize: size == StickerSize.large ? AppSpacing.s28 : AppSpacing.s20,
        iconColor: affordable ? AppTheme.ink : AppTheme.yellow,
      ),
      semanticLabel: l10n.lockerBuy(unlock.price),
      // Coins and ownership change in one step; equipping is the player's next tap.
      onPressed: affordable
          ? () {
              if (ref.read(progressionProvider.notifier).buy(item.id) == null) ref.read(hapticsProvider).capture();
            }
          : null,
    );
  }
  if (unlock is Purchase && ref.watch(storeAvailableProvider)) {
    return StickerButton(
      label: packLabel ?? l10n.lockerGetSupporterPack,
      size: size,
      semanticLabel: l10n.lockerGetSupporterPack,
      onPressed: () => showPackOffer(context),
    );
  }
  return null;
}
