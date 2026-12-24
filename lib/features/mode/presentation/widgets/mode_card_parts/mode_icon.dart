part of '../mode_card.dart';

/// A tiny board that tells the modes apart at a glance: Classic is a full board, Reset Rush one captured board with
/// the rest wiped.
class _ModeIcon extends StatelessWidget {
  const _ModeIcon({required this.variant});

  final GameVariant variant;

  static const _o = AppTheme.cardRaised;
  static const _t = AppTheme.teal;
  static const _p = AppTheme.pink;
  static const _y = AppTheme.yellow;

  @override
  Widget build(BuildContext context) {
    final boards = switch (variant) {
      GameVariant.classic => const [_t, _o, _p, _o, _y, _o, _p, _o, _t],
      GameVariant.resetRush => const [_o, _o, _o, _o, _p, _o, _o, _o, _o],
    };
    return Container(
      width: AppSpacing.s48,
      height: AppSpacing.s48,
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(AppSpacing.s12)),
      child: Column(
        spacing: AppSpacing.s2,
        children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(
                spacing: AppSpacing.s2,
                children: [
                  for (var col = 0; col < 3; col++)
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: boards[row * 3 + col],
                          borderRadius: BorderRadius.circular(AppSpacing.s3),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
