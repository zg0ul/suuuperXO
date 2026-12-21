part of '../settings_screen.dart';

/// Copies the id a player sends when they need help with a purchase. The row shows its start; the copy is complete.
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
              Expanded(
                child: ExcludeSemantics(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: AppTypography.style(AppTypography.body, color: AppTheme.muted),
                    ),
                  ),
                ),
              ),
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
