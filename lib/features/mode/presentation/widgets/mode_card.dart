import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/play_selection.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'mode_card_parts/mode_icon.dart';

/// The mode and clock the next match will use. Opens the mode list to change them.
class ModeCard extends ConsumerWidget {
  const ModeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pick = ref.watch(playSelectionProvider);
    final name = variantName(l10n, pick.variant);
    final clock = timeControlLabel(l10n, pick.timeControl);
    return StickerCard(
      color: AppTheme.cardRaised,
      radius: AppSpacing.s20,
      depth: AppSticker.shadow,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s8),
      semanticLabel: '${l10n.mode}: $name, $clock. ${l10n.modeChange}',
      onTap: () => unawaited(context.push<void>('/modes')),
      child: Row(
        children: [
          _ModeIcon(variant: pick.variant),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mode.toUpperCase(),
                  style: AppTypography.style(
                    AppTypography.labelSmall,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                    letterSpacing: AppTypography.labelTracking,
                    height: 1.1,
                  ),
                ),
                Text(
                  name,
                  style: AppTypography.style(
                    AppTypography.title,
                    weight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Text(
                  clock,
                  style: AppTypography.style(
                    AppTypography.bodySmall,
                    weight: FontWeight.w500,
                    color: AppTheme.muted,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text(
            l10n.modeChange,
            style: AppTypography.style(AppTypography.body, weight: FontWeight.w700, color: AppTheme.yellow),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.yellow, size: AppSpacing.s24),
        ],
      ),
    );
  }
}
