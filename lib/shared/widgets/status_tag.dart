import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';

enum TagKind { equipped, owned, locked, rare, epic, legendary }

/// Small status label for items (equipped / owned / locked) and rarity. [label] is localized by the caller.
class StatusTag extends StatelessWidget {
  const StatusTag({super.key, required this.label, required this.kind});

  final String label;
  final TagKind kind;

  @override
  Widget build(BuildContext context) {
    final fill = switch (kind) {
      TagKind.equipped => AppTheme.teal,
      TagKind.owned => Colors.white,
      TagKind.locked => AppTheme.disabledInk,
      TagKind.rare => AppTheme.periwinkle,
      TagKind.epic => AppTheme.pink,
      TagKind.legendary => AppTheme.yellow,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppSpacing.s12),
        border: Border.all(color: AppTheme.ink, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s2),
        child: Text(
          label,
          style: AppTypography.style(AppTypography.labelSmall, weight: FontWeight.w700, color: AppTheme.ink),
        ),
      ),
    );
  }
}
