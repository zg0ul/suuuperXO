part of '../home_screen.dart';

class _Blob extends StatelessWidget {
  static const _size = 220.0;

  final Alignment alignment;
  final Color color;

  const _Blob({required this.alignment, required this.color});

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
