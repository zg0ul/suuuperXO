part of '../mode_screen.dart';

/// A filled tick on the chosen option, an empty ring on the others, so colour is never the only sign.
class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected, required this.accent});

  final bool selected;

  /// The chosen card's colour, used for the tick.
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.s24,
      height: AppSpacing.s24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppTheme.ink : null,
        border: selected ? null : Border.all(color: AppTheme.muted, width: 2),
      ),
      child: selected ? Icon(Icons.check_rounded, color: accent, size: AppSpacing.s18) : null,
    );
  }
}
