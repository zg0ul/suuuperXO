part of '../join_room_screen.dart';

class _Invitation extends ConsumerWidget {
  const _Invitation({required this.rules, required this.joining, required this.onJoin});

  final String rules;
  final bool joining;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s16),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s16,
                  children: [
                    SpeechBubble(text: l10n.joinBubble),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.s20,
                      children: [
                        // The host always opens as X; the guest joins as O.
                        CharacterView(
                          characterId: opponentCharacterFor(mine),
                          state: CharacterState.happy,
                          size: 128,
                          side: Player.playerOne,
                        ),
                        CharacterView(characterId: mine, size: 128, side: Player.playerTwo),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            rules,
            textAlign: TextAlign.center,
            style: AppTypography.style(AppTypography.title, weight: FontWeight.w600, color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.s16),
          StickerButton(label: joining ? l10n.joinJoining : l10n.joinGame, onPressed: joining ? null : onJoin),
        ],
      ),
    );
  }
}
