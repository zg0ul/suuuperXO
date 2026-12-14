import 'package:material_ui/material_ui.dart';

/// A soft circle of colour behind a screen's content, placed by [alignment] (which may sit past the edges).
class BackdropBlob extends StatelessWidget {
  const BackdropBlob({super.key, required this.alignment, required this.color});

  static const _size = 220.0;

  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.1)),
        child: const SizedBox.square(dimension: _size),
      ),
    );
  }
}
