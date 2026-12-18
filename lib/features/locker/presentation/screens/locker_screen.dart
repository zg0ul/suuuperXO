import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/locker_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/locker/presentation/locker_preview_fixtures.dart';
import 'package:suuuperxo/features/locker/presentation/locker_tab.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_card.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/mini_board.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/unlock_progress_info.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/presentation/widgets/store_section.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'locker_screen_parts/category_tabs.dart';
part 'locker_screen_parts/item_grid.dart';
part 'locker_screen_parts/stage.dart';
part 'locker_screen_parts/unlock_next.dart';
part 'locker_screen_parts/unlock_row.dart';

/// Browse every cosmetic per category, see what is still locked and how far along it is, and open an item to
/// preview and equip it.
class LockerScreen extends HookConsumerWidget {
  const LockerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = useState(LockerTab.characters);
    final entitlements = ref.watch(entitlementsProvider);
    final loadout = ref.watch(loadoutProvider);
    final entries = [
      for (final item in [for (final category in tab.value.categories) ...cosmeticsIn(category)])
        if (item.availability == Availability.available)
          (item: item, status: lockerStatusOf(item, entitlements: entitlements, loadout: loadout)),
    ];

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.locker,
                      style: AppTypography.style(
                        AppTypography.headlineLarge,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const CoinPill(),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s20),
                children: [
                  const _Stage(),
                  const SizedBox(height: AppSpacing.s16),
                  _CategoryTabs(selected: tab.value, onSelected: (value) => tab.value = value),
                  const SizedBox(height: AppSpacing.s16),
                  _ItemGrid(entries: entries),
                  _UnlockNext(
                    items: [
                      for (final e in entries)
                        if (e.status == LockerStatus.locked) e.item,
                    ],
                  ),
                  if (ref.watch(storeAvailableProvider)) ...[
                    const SizedBox(height: AppSpacing.s24),
                    const StoreSection(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
