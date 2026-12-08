part of '../tutorial_screen.dart';

/// Ola with her speech bubble; the face carries the mood, the bubble carries the lesson.
class _TutorialGuide extends StatelessWidget {
  const _TutorialGuide({required this.mood, required this.line});

  final CharacterState mood;
  final String line;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CharacterView(characterId: CosmeticIds.characterOla, state: mood, size: 72),
        const SizedBox(width: AppSpacing.s12),
        Expanded(child: SpeechBubble(text: line)),
      ],
    );
  }
}
