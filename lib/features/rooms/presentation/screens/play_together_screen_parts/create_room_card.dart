part of '../play_together_screen.dart';

class _CreateRoomCard extends StatelessWidget {
  const _CreateRoomCard({
    required this.variant,
    required this.onVariantChange,
    required this.turnSeconds,
    required this.onTurnSecondsChange,
    required this.onCreate,
    required this.busy,
  });

  final GameVariant variant;
  final ValueChanged<GameVariant>? onVariantChange;
  final int? turnSeconds;
  final ValueChanged<int?>? onTurnSecondsChange;
  final VoidCallback? onCreate;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StickerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.roomGameMode,
            style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final choice in GameVariant.values)
                TabChip(
                  label: variantName(l10n, choice),
                  selected: choice == variant,
                  onTap: () => onVariantChange?.call(choice),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            variantTagline(l10n, variant),
            style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
          ),
          const SizedBox(height: AppSpacing.s20),
          Text(
            l10n.turnTimer,
            style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final seconds in const [null, 15, 30, 60])
                TabChip(
                  label: seconds == null ? l10n.turnTimerNone : l10n.turnTimerSeconds(seconds),
                  selected: seconds == turnSeconds,
                  onTap: () => onTurnSecondsChange?.call(seconds),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          StickerButton(label: busy ? l10n.roomCheckingConnection : l10n.hostRoom, onPressed: onCreate),
          const SizedBox(height: AppSpacing.s12),
          Text(
            l10n.createRoomHint,
            style: AppTypography.style(AppTypography.body, weight: FontWeight.w500, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
