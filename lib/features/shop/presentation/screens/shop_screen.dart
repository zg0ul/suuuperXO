import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'shop_screen_parts/remove_ads_card.dart';
part 'shop_screen_parts/theme_tile.dart';

class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(equippedBoardThemeProvider);

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.border)),
              ),
              child: Text(
                context.l10n.shop,
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.w700,
                  fontSize: AppTypography.title,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s16),
                children: [
                  const _RemoveAdsCard(),
                  Text(
                    context.l10n.themes,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: AppTypography.labelSmall,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                      letterSpacing: AppTypography.tabTracking,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    context.l10n.themesFreeNote,
                    style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.label, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: AppSpacing.s12,
                    mainAxisSpacing: AppSpacing.s12,
                    children: [
                      for (final theme in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>())
                        _ThemeTile(
                          theme: theme,
                          equipped: theme.id == current.id,
                          onTap: () {
                            ref.read(hapticsProvider).select();
                            ref.read(loadoutProvider.notifier).equip(theme.id);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
