import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/achievements_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// A card on Stats with the player's level and achievement count, opening the Achievements screen.
class AchievementsLink extends ConsumerWidget {
  const AchievementsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final progress = ref.watch(progressionProvider);
    final unlocked = achievementCatalog.where((a) => progress.achievements.containsKey(a.id)).length;
    final subtitle = l10n.achievementsSubtitle(unlocked, achievementCatalog.length);
    return StickerCard(
      color: AppTheme.cardRaised,
      radius: AppSticker.radiusSm,
      depth: AppSticker.shadowSm,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
      semanticLabel: '${l10n.achievements}, $subtitle, ${l10n.levelLabel(progress.level.level)}',
      onTap: () => unawaited(context.push<void>(AchievementsRoute.path)),
      child: Row(
        children: [
          const LevelBadge(size: AppSpacing.s40),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.achievements,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
                ),
                Text(
                  subtitle,
                  style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w600, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.muted, size: AppSpacing.s28),
        ],
      ),
    );
  }
}
