part of '../setup_screen.dart';

class _PlayerCard extends HookConsumerWidget {
  final int player;
  final String symbol;
  final Color color;
  final TextEditingController controller;
  final int avatarIdx;
  final ValueChanged<int> onAvatarChange;
  final bool isBot;
  final BotDifficulty difficulty;
  final ValueChanged<BotDifficulty> onDifficultyChange;

  const _PlayerCard({
    required this.player,
    required this.symbol,
    required this.color,
    required this.controller,
    required this.avatarIdx,
    required this.onAvatarChange,
    required this.isBot,
    required this.difficulty,
    required this.onDifficultyChange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Player header
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(6)),
                child: Center(
                  child: Text(
                    symbol,
                    style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.w800,
                      fontSize: AppTypography.body,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s10),
              Text(
                context.l10n.playerNumber(player),
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.w600,
                  fontSize: AppTypography.body,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),

          // Avatar picker
          SizedBox(
            height: AppSpacing.s56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s10),
              itemBuilder: (_, i) {
                final selected = avatarIdx == i;
                return GestureDetector(
                  onTap: () => onAvatarChange(i),
                  child: AnimatedScale(
                    scale: selected ? 1.1 : 1.0,
                    duration: const Duration(milliseconds: 150),
                    child: AvatarWidget(seed: i, size: 48, showRing: selected, ringColor: color),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.s16),

          // Name input
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.33), width: 1.5)),
            ),
            padding: const EdgeInsets.only(bottom: AppSpacing.s6),
            child: TextField(
              controller: controller,
              style: GoogleFonts.spaceGrotesk(
                fontWeight: FontWeight.w600,
                fontSize: AppTypography.titleSmall,
                color: AppTheme.textPrimary,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                hintText: isBot ? context.l10n.bot : context.l10n.playerNumber(player),
              ),
              cursorColor: AppTheme.textSecondary,
            ),
          ),

          // Bot difficulty
          if (isBot) ...[
            const SizedBox(height: AppSpacing.s14),
            Text(
              context.l10n.difficulty,
              style: GoogleFonts.spaceGrotesk(
                fontSize: AppTypography.labelSmall,
                color: AppTheme.textSecondary,
                letterSpacing: AppTypography.labelTracking,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            Row(
              children: BotDifficulty.values.map((d) {
                final active = difficulty == d;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s6),
                    child: GestureDetector(
                      onTap: () => onDifficultyChange(d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                        decoration: BoxDecoration(
                          color: active ? color.withValues(alpha: 0.13) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: active ? color : Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Center(
                          child: Text(
                            switch (d) {
                              BotDifficulty.easy => context.l10n.easy,
                              BotDifficulty.medium => context.l10n.medium,
                              BotDifficulty.hard => context.l10n.hard,
                              BotDifficulty.impossible => context.l10n.impossible,
                            },
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: AppTypography.caption,
                              fontWeight: FontWeight.w600,
                              color: active ? color : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
