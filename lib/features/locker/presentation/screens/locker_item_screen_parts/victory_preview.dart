part of '../locker_item_screen.dart';

/// The celebration playing on the results backdrop behind the equipped mascot, with a button to watch it again.
class _VictoryPreview extends HookConsumerWidget {
  const _VictoryPreview({required this.item});

  final CosmeticDefinition item;

  static const _stageHeight = 280.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final plays = useState(0);
    final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
    final radius = BorderRadius.circular(AppSpacing.s16);
    return Column(
      children: [
        SizedBox(
          height: _stageHeight,
          child: ClipRRect(
            borderRadius: radius,
            child: ColoredBox(
              color: AppTheme.canvas,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // A new key restarts the celebration from its first frame.
                  KeyedSubtree(
                    key: ValueKey(plays.value),
                    child: VictoryCelebration(celebrationId: item.id),
                  ),
                  Center(
                    child: CharacterView(characterId: mine, state: CharacterState.victory, size: AppSpacing.s80 * 2),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        IntrinsicWidth(
          child: StickerButton(
            label: l10n.cosmeticVictoryReplay,
            icon: Icons.refresh_rounded,
            size: StickerSize.small,
            variant: StickerVariant.secondary,
            expand: false,
            onPressed: () => plays.value++,
          ),
        ),
      ],
    );
  }
}
