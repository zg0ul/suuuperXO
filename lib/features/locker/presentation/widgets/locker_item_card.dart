import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/locker_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_item_art.dart';
import 'package:suuuperxo/features/locker/presentation/widgets/locker_status_tags.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// One grid cell of the Locker. Locked items are dimmed but open their detail like any other.
class LockerItemCard extends StatelessWidget {
  const LockerItemCard({super.key, required this.item, required this.status});

  final CosmeticDefinition item;
  final LockerStatus status;

  static const _lockedArtOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locked = status == LockerStatus.locked;
    final equipped = status == LockerStatus.equipped;
    final name = item.name(l10n);

    return StickerCard(
      borderColor: equipped ? AppTheme.yellow : AppTheme.ink,
      padding: const EdgeInsets.all(AppSpacing.s12),
      selected: equipped,
      semanticLabel: l10n.lockerItemSemantics(name, item.kind(l10n), status.label(l10n).toLowerCase()),
      onTap: () => context.pushNamed(LockerItemRoute.name, pathParameters: {LockerItemRoute.itemId: item.id}),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (locked) const Icon(Icons.lock_rounded, color: AppTheme.muted, size: AppSpacing.s20),
              Expanded(
                child: LockerStatusTags(item: item, status: status),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Opacity(
            opacity: locked ? _lockedArtOpacity : 1,
            child: LockerItemArt(item: item),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            name,
            textAlign: TextAlign.center,
            style: AppTypography.style(
              AppTypography.titleSmall,
              weight: FontWeight.w700,
              color: locked ? AppTheme.muted : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
