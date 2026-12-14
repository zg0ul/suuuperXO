import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';

/// A free-move explanation above the board. Wraps to a second line, and shrinks rather than push the board down.
class FreeMoveBubble extends StatelessWidget {
  const FreeMoveBubble({super.key, required this.text});

  final String text;

  /// Wider than this and the line gets too long to read at a glance.
  static const _maxWidth = 360.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: SpeechBubble(text: text),
        ),
      ),
    );
  }
}
