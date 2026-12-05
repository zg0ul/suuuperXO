part of '../game_screen.dart';

class _PlayerIndicator extends StatelessWidget {
  final String name;
  final int avatarSeed;
  final Color color;
  final bool active;
  final String symbol;
  final bool reverse;

  const _PlayerIndicator({
    required this.name,
    required this.avatarSeed,
    required this.color,
    required this.active,
    required this.symbol,
    required this.reverse,
  });

  @override
  Widget build(BuildContext context) {
    final nameWidget = Column(
      crossAxisAlignment: reverse ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w600,
            fontSize: AppTypography.bodySmall,
            color: AppTheme.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          symbol,
          style: GoogleFonts.spaceGrotesk(
            fontWeight: FontWeight.w700,
            fontSize: AppTypography.labelSmall,
            color: color,
          ),
        ),
      ],
    );

    final avatar = AvatarWidget(seed: avatarSeed, size: 36, showRing: active, ringColor: color);

    return AnimatedOpacity(
      opacity: active ? 1.0 : 0.4,
      duration: const Duration(milliseconds: 300),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: reverse
            ? [nameWidget, const SizedBox(width: AppSpacing.s8), avatar]
            : [avatar, const SizedBox(width: AppSpacing.s8), nameWidget],
      ),
    );
  }
}
