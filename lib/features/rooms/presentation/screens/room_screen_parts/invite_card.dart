part of '../room_screen.dart';

/// The host's way to bring a friend in: share sheet first, then the link or the code by hand.
class _InviteCard extends ConsumerWidget {
  const _InviteCard({required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final link = ref.watch(inviteLinkProvider(code)).toString();

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: link));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.inviteLinkCopied)));
    }

    Future<void> share() async {
      final box = context.findRenderObject();
      final origin = box is RenderBox ? box.localToGlobal(Offset.zero) & box.size : null;
      try {
        await ref.read(inviteSharerProvider)(l10n.inviteMessage(link, code), origin: origin);
        ref.read(appAnalyticsProvider).inviteShared();
      } on Exception {
        // No share sheet on this device: the link on the clipboard still gets the friend in.
        await copy();
      }
    }

    return Column(
      spacing: AppSpacing.s12,
      children: [
        StickerButton(label: l10n.inviteFriend, icon: Icons.ios_share_rounded, onPressed: () => unawaited(share())),
        StickerCard(
          color: AppTheme.card,
          radius: AppSticker.radiusSm,
          depth: AppSticker.shadowSm,
          child: Row(
            spacing: AppSpacing.s12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.roomCode,
                      style: AppTypography.style(AppTypography.label, weight: FontWeight.w600, color: AppTheme.muted),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SelectableText(
                        code,
                        maxLines: 1,
                        style: AppTypography.style(
                          AppTypography.headlineSmall,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              StickerButton(
                label: l10n.copyInviteLink,
                onPressed: () => unawaited(copy()),
                variant: StickerVariant.secondary,
                size: StickerSize.small,
                expand: false,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
