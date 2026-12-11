part of '../setup_screen.dart';

/// One side: its mascot, the mark it plays, an optional name, and for the bot its difficulty.
class _PlayerCard extends StatelessWidget {
  final Player side;
  final String characterId;
  final TextEditingController controller;
  final String hint;
  final BotDifficulty? difficulty;
  final ValueChanged<BotDifficulty>? onDifficultyChange;

  const _PlayerCard({
    required this.side,
    required this.characterId,
    required this.controller,
    required this.hint,
    this.difficulty,
    this.onDifficultyChange,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StickerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CharacterView(
                characterId: characterId,
                state: CharacterState.idle,
                size: 56,
                side: side,
                showBadge: false,
              ),
              const SizedBox(width: AppSpacing.s12),
              Semantics(label: side == Player.playerOne ? l10n.sideX : l10n.sideO, child: SideMark(side)),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLength: 16,
                  textCapitalization: TextCapitalization.words,
                  style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w600, color: Colors.white),
                  cursorColor: AppTheme.yellow,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: AppTypography.style(
                      AppTypography.titleLarge,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: AppTheme.ink.withValues(alpha: 0.35),
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSticker.radiusSm),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (difficulty case final current?) ...[
            const SizedBox(height: AppSpacing.s16),
            Text(
              l10n.difficulty,
              style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w600, color: AppTheme.muted),
            ),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final d in BotDifficulty.values)
                  TabChip(
                    label: switch (d) {
                      BotDifficulty.easy => l10n.easy,
                      BotDifficulty.medium => l10n.medium,
                      BotDifficulty.hard => l10n.hard,
                      BotDifficulty.impossible => l10n.impossible,
                    },
                    selected: d == current,
                    onTap: () => onDifficultyChange?.call(d),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
