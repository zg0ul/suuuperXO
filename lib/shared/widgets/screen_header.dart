import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_icon_button.dart';

/// Back button, title and an optional short yellow subtitle, for screens outside the tab bar. Everything hangs from the
/// same top line as a tab's header, so the back button and a [trailing] coin pill never move between screens.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.trailing, required this.onBack});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s12, AppSpacing.s20, AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StickerIconButton(
            icon: Icons.chevron_left_rounded,
            iconSize: AppSpacing.s32,
            label: context.l10n.lockerBack,
            onTap: onBack,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.s48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.style(
                      AppTypography.headlineLarge,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: AppTypography.style(AppTypography.body, weight: FontWeight.w600, color: AppTheme.yellow),
                    ),
                ],
              ),
            ),
          ),
          if (trailing case final trailing?) ...[const SizedBox(width: AppSpacing.s10), trailing],
        ],
      ),
    );
  }
}
