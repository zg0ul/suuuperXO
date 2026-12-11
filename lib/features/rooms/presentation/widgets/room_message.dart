import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';

/// A mascot, one sentence and up to two ways forward: connecting, closed and failed states.
class RoomMessage extends StatelessWidget {
  const RoomMessage({
    super.key,
    required this.text,
    this.mascot = CharacterState.thinking,
    this.action,
    this.secondary,
  });

  final String text;
  final CharacterState mascot;
  final ({String label, VoidCallback onPressed})? action;
  final ({String label, VoidCallback onPressed})? secondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s16,
          children: [
            CharacterView(characterId: CosmeticIds.characterOla, state: mascot, size: 120),
            Semantics(
              liveRegion: true,
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: AppTypography.style(AppTypography.title, weight: FontWeight.w600, color: Colors.white),
              ),
            ),
            if (action case final action?)
              StickerButton(label: action.label, onPressed: action.onPressed, size: StickerSize.medium),
            if (secondary case final secondary?)
              StickerButton(
                label: secondary.label,
                onPressed: secondary.onPressed,
                variant: StickerVariant.secondary,
                size: StickerSize.medium,
              ),
          ],
        ),
      ),
    );
  }
}
