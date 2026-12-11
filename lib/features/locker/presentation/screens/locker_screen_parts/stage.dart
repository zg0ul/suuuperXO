part of '../locker_screen.dart';

/// The equipped look at a glance: your character next to a small board in your symbols and theme.
class _Stage extends ConsumerWidget {
  const _Stage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final character = ref.watch(loadoutProvider)[CosmeticCategory.character] ?? CosmeticIds.characterExo;
    final name = cosmeticById(character)?.name(l10n) ?? character;
    return StickerCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpeechBubble(text: l10n.lockerStageBubble),
              const SizedBox(height: AppSpacing.s8),
              CharacterView(
                characterId: character,
                state: CharacterState.happy,
                side: Player.playerOne,
                size: AppSpacing.s80 + AppSpacing.s16,
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                name,
                style: AppTypography.style(AppTypography.bodySmall, weight: FontWeight.w600, color: AppTheme.muted),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(child: MiniBoard(board: stageBoard)),
        ],
      ),
    );
  }
}
