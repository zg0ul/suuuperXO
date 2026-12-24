part of '../home_screen.dart';

/// Exo and Ola, tilted like stickers on the wall, with a speech bubble from Ola.
class _Hero extends StatelessWidget {
  const _Hero({required this.compact});

  final bool compact;

  static const _tiltExo = -0.14;
  static const _tiltOla = 0.1;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s28),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Transform.rotate(
                angle: _tiltExo,
                child: CharacterView(characterId: CosmeticIds.characterExo, size: compact ? AppSpacing.s72 : 112),
              ),
              const SizedBox(width: AppSpacing.s12),
              Transform.rotate(
                angle: _tiltOla,
                child: CharacterView(characterId: CosmeticIds.characterOla, size: compact ? AppSpacing.s64 : 96),
              ),
            ],
          ),
          // Directional, so the bubble follows Ola when Arabic puts her on the left.
          PositionedDirectional(
            end: -AppSpacing.s40,
            top: -AppSpacing.s28,
            child: SpeechBubble(text: context.l10n.heroBubble),
          ),
        ],
      ),
    );
  }
}
