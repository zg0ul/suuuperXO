import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

/// Back button, title and a short yellow subtitle, for screens outside the tab bar.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, required this.subtitle, required this.onBack});

  final String title;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s8),
      child: Row(
        children: [
          StickerCard(
            color: AppTheme.cardRaised,
            radius: AppSticker.radiusSm,
            depth: AppSticker.shadowSm,
            padding: EdgeInsets.zero,
            width: AppSpacing.s48,
            height: AppSpacing.s48,
            semanticLabel: context.l10n.lockerBack,
            onTap: onBack,
            child: const Center(
              child: Icon(Icons.chevron_left_rounded, color: Colors.white, size: AppSpacing.s32),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.style(AppTypography.headlineLarge, weight: FontWeight.w700, color: Colors.white),
                ),
                Text(
                  subtitle,
                  style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.yellow),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
