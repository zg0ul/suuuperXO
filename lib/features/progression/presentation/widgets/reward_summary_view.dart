import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/economy.dart';
import 'package:suuuperxo/features/progression/domain/level_curve.dart';
import 'package:suuuperxo/features/progression/presentation/achievement_copy.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'reward_summary_view_parts/reward_line.dart';
part 'reward_summary_view_parts/xp_bar.dart';

/// What a finished match or puzzle paid: XP filling the level bar (with a level-up moment), coins, and anything newly
/// unlocked. Shows nothing until the reward for [eventId] is known (an online match: once the server has finished it),
/// and never takes input, so the buttons around it stay usable the whole time.
///
/// With reduced motion the final values show at once. A level-up or unlock gives one haptic.
class RewardSummaryView extends HookConsumerWidget {
  const RewardSummaryView({super.key, required this.eventId, this.onDoubleCoins});

  final String eventId;

  /// The future rewarded-ad coin doubler. Shown only when [Economy.rewardedDoublerEnabled], which is off: no ad is
  /// loaded anywhere for it.
  final VoidCallback? onDoubleCoins;

  static const _fill = Duration(milliseconds: 1200);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(rewardReportProvider(eventId));
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(duration: _fill);
    useEffect(() {
      if (report == null) return null;
      if (reduceMotion) {
        controller.value = 1;
      } else {
        controller.forward(from: 0);
      }
      if (report.levelsGained > 0 || report.achievements.isNotEmpty || report.cosmetics.isNotEmpty) {
        ref.read(hapticsProvider).capture();
      }
      return null;
    }, [report]);
    final t = useAnimation(CurvedAnimation(parent: controller, curve: Curves.easeOutCubic));

    if (report == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    if (report.tooShort) {
      return Text(
        l10n.rewardTooShort(Economy.minMoves),
        textAlign: TextAlign.center,
        style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.muted),
      );
    }

    final shown = LevelProgress.of(report.xpBefore + (report.xp * (reduceMotion ? 1 : t)).round());
    final levelledUp = shown.level > report.before.level;
    final done = reduceMotion || t >= 1;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(AppSticker.radiusSm),
          border: Border.all(color: AppTheme.ink, width: AppSticker.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                LevelBadge(progress: shown, size: AppSpacing.s40),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            l10n.rewardXp(report.xp),
                            style: AppTypography.style(
                              AppTypography.titleSmall,
                              weight: FontWeight.w700,
                              color: AppTheme.yellow,
                            ),
                          ),
                          const Spacer(),
                          if (report.coins > 0)
                            Semantics(
                              label: l10n.rewardCoinsSemantics(report.coins),
                              excludeSemantics: true,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.monetization_on_rounded,
                                    color: AppTheme.yellow,
                                    size: AppSpacing.s18,
                                  ),
                                  const SizedBox(width: AppSpacing.s4),
                                  Text(
                                    l10n.rewardCoins(report.coins),
                                    style: AppTypography.style(
                                      AppTypography.titleSmall,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      _XpBar(fraction: shown.fraction),
                    ],
                  ),
                ),
              ],
            ),
            if (levelledUp && done)
              _RewardLine(
                icon: Icons.arrow_circle_up_rounded,
                text: l10n.rewardLevelUp(report.after.level),
                color: AppTheme.yellow,
              ),
            for (final id in report.achievements)
              _RewardLine(
                icon: Icons.emoji_events_rounded,
                text: l10n.rewardAchievement(achievementName(l10n, id)),
                color: AppTheme.yellow,
              ),
            for (final id in report.cosmetics)
              if (cosmeticById(id) case final item?)
                _RewardLine(
                  icon: Icons.checkroom_rounded,
                  text: l10n.rewardNewItem(item.name(l10n)),
                  color: AppTheme.teal,
                ),
            if (report.coinCapReached)
              _RewardLine(icon: Icons.info_outline_rounded, text: l10n.rewardCoinCap, color: AppTheme.muted),
            if (Economy.rewardedDoublerEnabled && report.coins > 0 && onDoubleCoins != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: onDoubleCoins,
                  icon: const Icon(Icons.play_circle_rounded, color: AppTheme.yellow),
                  label: Text(
                    l10n.rewardDoubleCoins,
                    style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
