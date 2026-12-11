import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/locker/presentation/locker_item_labels.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/status_tag.dart';

/// Rarity (when not common) and ownership status of an item, wrapping onto a second line if it must.
class LockerStatusTags extends StatelessWidget {
  const LockerStatusTags({super.key, required this.item, required this.status, this.alignment = WrapAlignment.end});

  final CosmeticDefinition item;
  final LockerStatus status;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rarity = item.rarityTag(l10n);
    return Wrap(
      alignment: alignment,
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s4,
      children: [
        if (rarity != null) StatusTag(label: rarity.label, kind: rarity.kind),
        StatusTag(label: status.label(l10n), kind: status.tagKind),
      ],
    );
  }
}
