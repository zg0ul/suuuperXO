part of '../settings_screen.dart';

/// Deletes this player's online identity and data after asking once. Local games and stats are not touched.
class _DeleteDataRow extends HookConsumerWidget {
  const _DeleteDataRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final busy = useState(false);

    Future<void> delete() async {
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        // Stops below the ad banner, however tall it gets.
        useSafeArea: true,
        builder: (_) => const _DeleteDataSheet(),
      );
      if (confirmed != true || !context.mounted) return;
      busy.value = true;
      final messenger = ScaffoldMessenger.of(context);
      String message;
      try {
        message = switch (await ref.read(deleteOnlineDataProvider)()) {
          OnlineDataDeletion.deleted => l10n.onlineDataDeleted,
          OnlineDataDeletion.nothingStored => l10n.noOnlineData,
        };
      } on Exception {
        message = l10n.onlineDataDeleteFailed;
      }
      if (context.mounted) busy.value = false;
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }

    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        onTap: busy.value ? null : delete,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.deleteOnlineData,
                  style: AppTypography.style(AppTypography.titleSmall, weight: FontWeight.w600, color: AppTheme.pink),
                ),
              ),
              if (busy.value)
                const SizedBox.square(
                  dimension: AppSpacing.s20,
                  child: CircularProgressIndicator(strokeWidth: AppSpacing.s2, color: AppTheme.muted),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
