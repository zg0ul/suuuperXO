part of '../play_together_screen.dart';

/// Accepts a code, a link or a whole pasted invitation, then opens the same screen an invite link does.
class _EnterCodeCard extends HookWidget {
  const _EnterCodeCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final input = useTextEditingController();
    final text = useValueListenable(input).text;
    final invalid = useState(false);

    void submit() {
      final code = inviteCodeFrom(text);
      invalid.value = code == null;
      if (code == null) return;
      FocusScope.of(context).unfocus();
      unawaited(context.pushNamed<void>(JoinRoomRoute.name, pathParameters: {JoinRoomRoute.code: code}));
    }

    return StickerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.haveInvite,
            style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: input,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.go,
            onChanged: (_) => invalid.value = false,
            onSubmitted: (_) => submit(),
            style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w600, color: Colors.white),
            cursorColor: AppTheme.yellow,
            decoration: InputDecoration(
              hintText: l10n.inviteCodeHint,
              hintStyle: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w600, color: AppTheme.muted),
              errorText: invalid.value ? l10n.roomInvalidCode : null,
              errorStyle: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.pink),
              errorMaxLines: 2,
              filled: true,
              fillColor: AppTheme.ink.withValues(alpha: 0.35),
              contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSticker.radiusSm),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          StickerButton(
            label: l10n.joinRoom,
            onPressed: text.trim().isEmpty ? null : submit,
            variant: StickerVariant.accent,
            size: StickerSize.medium,
          ),
        ],
      ),
    );
  }
}
