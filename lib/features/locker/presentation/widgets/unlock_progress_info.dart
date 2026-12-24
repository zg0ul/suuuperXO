import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

/// How to unlock an item and how far along the player is: the condition, then (only when the condition is
/// measurable) a bar and its count. Conditions with no progress show their text alone.
class UnlockProgressInfo extends ConsumerWidget {
  const UnlockProgressInfo({
    super.key,
    required this.item,
    this.barHeight = AppSpacing.s12,
    this.color = AppTheme.muted,
  });

  final CosmeticDefinition item;
  final double barHeight;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final progress = ref.watch(unlockProgressProvider(item.id));
    final count = item.progressText(l10n, progress);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.unlockText(l10n, sold: ref.watch(storeAvailableProvider)),
          style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: color),
        ),
        if (progress != null && count != null) ...[
          const SizedBox(height: AppSpacing.s6),
          StickerProgressBar(value: progress.fraction, height: barHeight),
          const SizedBox(height: AppSpacing.s4),
          Text(
            count,
            style: AppTypography.style(AppTypography.label, weight: FontWeight.w600, color: color),
          ),
        ],
      ],
    );
  }
}
