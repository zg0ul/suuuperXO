part of '../achievements_screen.dart';

/// One achievement: name, what it asks, its reward, and its state (unlocked, progress, or locked).
class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement, required this.unlocked, required this.progress});

  final AchievementDefinition achievement;
  final bool unlocked;
  final ({int current, int target})? progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = progress;
    final state = unlocked
        ? l10n.achievementUnlocked
        : count != null
        ? l10n.achievementProgress(count.current.clamp(0, count.target), count.target)
        : l10n.achievementLocked;
    return Semantics(
      container: true,
      label: '${achievement.name(l10n)}, $state',
      child: StickerCard(
        color: unlocked ? AppTheme.cardRaised : AppTheme.card,
        radius: AppSticker.radiusSm,
        depth: AppSticker.shadowSm,
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: AppSpacing.s48,
              height: AppSpacing.s48,
              decoration: BoxDecoration(
                color: unlocked ? AppTheme.yellow : AppTheme.disabledFill,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.ink, width: AppSticker.border),
              ),
              child: Icon(
                unlocked ? Icons.emoji_events_rounded : Icons.lock_rounded,
                color: unlocked ? AppTheme.ink : AppTheme.muted,
                size: AppSpacing.s24,
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.name(l10n),
                    style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  Text(
                    achievement.description(l10n),
                    style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w500, color: AppTheme.muted),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    l10n.achievementReward(achievement.xp, achievement.coins),
                    style: AppTypography.style(AppTypography.label, weight: FontWeight.w700, color: AppTheme.yellow),
                  ),
                  if (!unlocked && count != null) ...[
                    const SizedBox(height: AppSpacing.s6),
                    StickerProgressBar(value: count.current / count.target, height: AppSpacing.s12),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Text(
              state,
              style: AppTypography.style(
                AppTypography.label,
                weight: FontWeight.w700,
                color: unlocked ? AppTheme.success : AppTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
