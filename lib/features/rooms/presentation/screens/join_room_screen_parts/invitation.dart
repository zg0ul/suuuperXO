part of '../join_room_screen.dart';

class _Invitation extends ConsumerWidget {
  const _Invitation({required this.rules, required this.hostCharacter, required this.joining, required this.onJoin});

  final String rules;

  /// As the host's app sent it; null or unknown shows a stand-in.
  final String? hostCharacter;
  final bool joining;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final theirs = friendCharacter(hostCharacter, mine: mine);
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
                    // The host always opens as X; the guest joins as O.
                    MatchColorsScope(
                      mine: mine,
                      theirs: theirs,
                      mySide: Player.playerTwo,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.s20,
                        children: [
                          CharacterView(
                            characterId: theirs,
                            state: CharacterState.happy,
                            size: 128,
                            side: Player.playerOne,
                          ),
                          CharacterView(characterId: mine, size: 128, side: Player.playerTwo),
                        ],
                      ),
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
