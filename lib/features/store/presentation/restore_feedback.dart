import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/store/application/purchase_controller.dart';
import 'package:suuuperxo/features/store/domain/purchase_outcome.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// Restores purchases and says what happened. Shared by Settings and the Locker so both read the same.
Future<void> restorePurchases(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final outcome = await ref.read(purchaseControllerProvider.notifier).restore();
  final message = switch (outcome) {
    null => null,
    RestoreOutcome.restored => l10n.storeRestoreRestored,
    RestoreOutcome.nothingToRestore => l10n.storeRestoreNothing,
    RestoreOutcome.failed || RestoreOutcome.unavailable => l10n.storeRestoreFailed,
  };
  if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
}
