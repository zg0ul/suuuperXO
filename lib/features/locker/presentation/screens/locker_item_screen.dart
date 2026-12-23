import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/match_colors_scope.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';
import 'package:suuuperxo/features/locker/presentation/locker_action.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/locker/presentation/locker_preview_fixtures.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_preview_scope.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_status_tags.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/mini_board.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/unlock_progress_info.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_icon_button.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'locker_item_screen_parts/board_preview.dart';
part 'locker_item_screen_parts/character_preview.dart';
part 'locker_item_screen_parts/item_header.dart';
part 'locker_item_screen_parts/victory_preview.dart';

/// A pushed full-screen page (not a sheet) so the preview gets the whole width and the system back gesture
/// works. Locked items are fully previewable; only the action differs.
class LockerItemScreen extends HookConsumerWidget {
  const LockerItemScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = cosmeticById(itemId);
    // The router redirects unknown ids away; this only guards the frame before the redirect lands.
    if (item == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final status = lockerStatusOf(
      item,
      entitlements: ref.watch(entitlementsProvider),
      loadout: ref.watch(loadoutProvider),
    );
    final locked = status == LockerStatus.locked;

    final unlock = item.unlock;
    final price = locked && unlock is Coins && item.availability == Availability.available ? unlock.price : null;
    final affordable = price != null && ref.watch(coinBalanceProvider) >= price;

    final action = status == LockerStatus.equipped
        ? StickerButton(label: l10n.equipped, onPressed: null)
        : lockerAction(context, ref, item, status);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ItemHeader(item: item, status: status),
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewport) => ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.s20,
                    AppSpacing.s8,
                    AppSpacing.s20,
                    AppSpacing.s16 + (action == null ? bottomInset : 0),
                  ),
                  children: [
                    StickerCard(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      child: switch (item.category) {
                        CosmeticCategory.character => _CharacterPreview(item: item),
                        CosmeticCategory.victoryCelebration => _VictoryPreview(item: item),
                        _ => _BoardPreview(
                          item: item,
                          viewportHeight: viewport.maxHeight - (action == null ? bottomInset : 0),
                        ),
                      },
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      item.description(l10n),
                      style: AppTypography.style(
                        AppTypography.bodyLarge,
                        weight: FontWeight.w500,
                        color: AppTheme.muted,
                      ),
                    ),
                    if (locked) ...[
                      const SizedBox(height: AppSpacing.s16),
                      StickerCard(
                        color: AppTheme.cardRaised,
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.lock_rounded, color: AppTheme.muted, size: AppSpacing.s20),
                                const SizedBox(width: AppSpacing.s8),
                                Expanded(
                                  child: Text(
                                    l10n.lockerPreviewOnly,
                                    style: AppTypography.style(
                                      AppTypography.bodyLarge,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            UnlockProgressInfo(item: item, barHeight: AppSpacing.s16),
                            if (price != null && !affordable) ...[
                              const SizedBox(height: AppSpacing.s8),
                              Text(
                                l10n.lockerNotEnoughCoins,
                                style: AppTypography.style(
                                  AppTypography.bodySmall,
                                  weight: FontWeight.w500,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (action != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s16 + bottomInset,
                ),
                child: action,
              ),
          ],
        ),
      ),
    );
  }
}
