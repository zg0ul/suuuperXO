part of '../settings_screen.dart';

/// Copies the id a player sends when they need help with a purchase. The id itself is never shown: it means nothing to
/// the player and only takes up the row.
class _SupportIdRow extends StatelessWidget {
  const _SupportIdRow({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: id));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.supportIdCopied)));
    }

    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: copy,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
          child: Row(
            spacing: AppSpacing.s12,
            children: [
              Text(
                context.l10n.supportId,
                style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: Colors.white),
              ),
              const Spacer(),
              Icon(
                Icons.copy_rounded,
                color: AppTheme.muted,
                semanticLabel: MaterialLocalizations.of(context).copyButtonLabel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
