part of '../room_screen.dart';

/// One fixed-height line for whatever needs attention, so the board never jumps. Shows [idle] when all is well.
class _ConnectionStrip extends StatelessWidget {
  const _ConnectionStrip({required this.state, required this.controller, this.idle});

  final RoomViewState state;
  final RoomController controller;
  final Widget? idle;

  // A move is already on the board, so "Sending" only appears when the answer is slow.
  static const _slowMove = Duration(milliseconds: 1500);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = state.error;
    final message = error != null
        ? l10n.roomError(error)
        : !state.fresh
        ? l10n.roomReconnecting
        : state.busy
        ? l10n.roomSending
        : null;
    final action = state.canRetry
        ? (label: l10n.roomRetry, onPressed: () => unawaited(controller.retry()))
        : state.fresh
        ? null
        : (label: l10n.roomReconnect, onPressed: controller.reconnect);

    final quiet = error == null && state.fresh && state.movePending;
    final strip = SizedBox(
      height: AppSpacing.s56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
        child: message == null
            ? Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: idle),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.s12,
                children: [
                  Flexible(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.style(
                          AppTypography.body,
                          weight: FontWeight.w600,
                          color: state.error == null ? AppTheme.muted : AppTheme.pink,
                        ),
                      ),
                    ),
                  ),
                  if (action case final action?)
                    StickerButton(
                      label: action.label,
                      onPressed: action.onPressed,
                      variant: StickerVariant.secondary,
                      size: StickerSize.small,
                      expand: false,
                    ),
                ],
              ),
      ),
    );
    return quiet ? strip.animate().fadeIn(delay: _slowMove) : strip;
  }
}
