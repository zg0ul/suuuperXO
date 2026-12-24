part of '../locker_screen.dart';

/// The preview: your look with [item] on, whether you own it or not, and what you can do about it. A board theme
/// colours the whole card, the way it colours a match.
class _Stage extends ConsumerWidget {
  const _Stage({required this.item, required this.status, required this.plays});

  final CosmeticDefinition item;
  final LockerStatus status;

  /// Changes on every tap, so an effect plays again.
  final int plays;

  /// The preview cannot scroll on its own, so its text stops growing here.
  static const _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = this.item;
    final theme = item is BoardThemeDefinition ? item : ref.watch(equippedBoardThemeProvider);
    final card = StickerCard(
      // The default theme's screen is the page colour itself, which would leave the card without a face.
      color: theme.screen == AppTheme.canvas ? AppTheme.card : theme.screen,
      padding: const EdgeInsets.all(AppSpacing.s14),
      child: Row(
        spacing: AppSpacing.s12,
        children: [
          Expanded(
            child: _StageInfo(item: item, status: status, theme: theme),
          ),
          Expanded(
            child: _StageBoard(item: item, plays: plays),
          ),
        ],
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: LockerPreviewScope(
        item: item,
        child: theme.screenIsLight ? LightSurface(child: card) : card,
      ),
    );
  }
}
