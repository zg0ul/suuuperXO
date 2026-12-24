import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/locker_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/locker/presentation/locker_action.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/locker/presentation/locker_preview_fixtures.dart';
import 'package:suuuperxo/features/locker/presentation/locker_tab.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_preview_scope.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/mini_board.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/unlock_progress_info.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/presentation/achievement_copy.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_amount.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/tab_header.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/features/store/presentation/widgets/store_section.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/nav_tab.dart';
import 'package:suuuperxo/shared/widgets/light_surface.dart';
import 'package:suuuperxo/shared/widgets/status_tag.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'locker_screen_parts/category_tabs.dart';
part 'locker_screen_parts/item_section.dart';
part 'locker_screen_parts/item_tile.dart';
part 'locker_screen_parts/landing_board.dart';
part 'locker_screen_parts/stage.dart';
part 'locker_screen_parts/stage_board.dart';
part 'locker_screen_parts/stage_info.dart';
part 'locker_screen_parts/unlock_chip.dart';

typedef _Entry = ({CosmeticDefinition item, LockerStatus status});

/// The Locker tab: a preview that wears whatever is tapped, over every item of one category. An owned item is equipped
/// at once; a locked one is only tried on, with the one thing that gets it right there.
class LockerScreen extends HookConsumerWidget {
  const LockerScreen({super.key});

  /// The least height, at normal text size, that fits the preview, the categories and about two rows of items. With
  /// less (a small phone with an ad), the preview scrolls away with the items.
  static const _pinnedHeight = 456.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = useState(LockerTab.characters);
    // The last item tapped. [taps] replays an effect when the same item is tapped again.
    final tapped = useState<({String id, int taps})?>(null);
    final scroll = useScrollController();

    // The tab stays alive behind the others, so leaving it takes a try-on off here. A page opened over the Locker also
    // pauses it, and coming back from that keeps the try-on.
    final paused = !TickerMode.valuesOf(context).enabled;
    final shell = StatefulNavigationShell.maybeOf(context);
    final left = paused && shell != null && shell.currentIndex != NavTab.locker.index;
    useEffect(() {
      if (left) tapped.value = null;
      return null;
    }, [left]);

    final entitlements = ref.watch(entitlementsProvider);
    final loadout = ref.watch(loadoutProvider);
    _Entry entry(CosmeticDefinition item) =>
        (item: item, status: lockerStatusOf(item, entitlements: entitlements, loadout: loadout));
    final entries = [
      for (final category in tab.value.categories)
        for (final item in cosmeticsIn(category))
          if (item.availability == Availability.available) entry(item),
    ];
    final locked = [
      for (final e in entries)
        if (e.status == LockerStatus.locked) e,
    ]..sort((a, b) => a.item.unlockOrder.compareTo(b.item.unlockOrder));
    final shown = entry(cosmeticById(tapped.value?.id ?? loadout[tab.value.categories.first]!)!);

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            TabHeader(title: l10n.locker, coinsOpenLocker: false),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bar = MediaQuery.paddingOf(context).bottom;
                  final pinned = constraints.maxHeight - bar >= MediaQuery.textScalerOf(context).scale(_pinnedHeight);

                  void tap(_Entry e) {
                    if (e.status == LockerStatus.owned) equipLockerItem(ref, e.item);
                    tapped.value = (id: e.item.id, taps: (tapped.value?.taps ?? 0) + 1);
                    if (pinned || !scroll.hasClients) return;
                    // Back up to the preview, to see it on.
                    if (MediaQuery.disableAnimationsOf(context)) return scroll.jumpTo(0);
                    unawaited(
                      scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic),
                    );
                  }

                  final top = Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.none),
                    child: Column(
                      children: [
                        _Stage(item: shown.item, status: shown.status, plays: tapped.value?.taps ?? 0),
                        const SizedBox(height: AppSpacing.s14),
                        _CategoryTabs(
                          selected: tab.value,
                          onSelected: (value) {
                            tab.value = value;
                            tapped.value = null;
                            if (pinned && scroll.hasClients) scroll.jumpTo(0);
                          },
                        ),
                      ],
                    ),
                  );

                  return Column(
                    children: [
                      if (pinned) top,
                      Expanded(
                        child: CustomScrollView(
                          controller: scroll,
                          slivers: [
                            if (!pinned) SliverToBoxAdapter(child: top),
                            _ItemSection(
                              title: l10n.lockerYours,
                              entries: [
                                for (final e in entries)
                                  if (e.status != LockerStatus.locked) e,
                              ],
                              shownId: shown.item.id,
                              onTap: tap,
                            ),
                            _ItemSection(
                              title: l10n.lockerStillToGet,
                              entries: locked,
                              shownId: shown.item.id,
                              onTap: tap,
                            ),
                            if (ref.watch(storeAvailableProvider))
                              const SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.s20,
                                  AppSpacing.s24,
                                  AppSpacing.s20,
                                  AppSpacing.none,
                                ),
                                sliver: SliverToBoxAdapter(child: StoreSection()),
                              ),
                            SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.s20 + bar)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
