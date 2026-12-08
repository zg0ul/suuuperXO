part of '../locker_screen.dart';

/// Locked items in the active tab, closest to unlocked first, each with its real progress.
class _UnlockNext extends ConsumerWidget {
  const _UnlockNext({required this.items});

  final List<CosmeticDefinition> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    // Items without measurable progress have nothing to rank by, so they go last.
    int remaining(CosmeticDefinition item) {
      final p = ref.watch(unlockProgressProvider(item.id));
      return p == null ? 1 << 30 : p.target - p.current;
    }

    final sorted = [...items]..sort((a, b) => remaining(a).compareTo(remaining(b)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.s24),
        Text(
          l10n.lockerUnlockNext,
          style: AppTypography.style(AppTypography.titleLarge, weight: FontWeight.w700, color: Colors.white),
        ),
        const SizedBox(height: AppSpacing.s12),
        for (final item in sorted) ...[_UnlockRow(item: item), const SizedBox(height: AppSpacing.s8)],
      ],
    );
  }
}
