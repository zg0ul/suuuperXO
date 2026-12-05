import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/board_theme.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class ShopScreen extends HookConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;
    final owned = useState<Set<BoardTheme>>({BoardTheme.defaultDark});
    final coins = useState(840);

    const themes = [
      _ThemeItem(BoardTheme.defaultDark, null, [Color(0xFF0D0F1A), Color(0xFF00D4AA), Color(0xFFFF6B9D)]),
      _ThemeItem(BoardTheme.arcticWhite, 120, [Color(0xFFF0F4FF), Color(0xFF2563EB), Color(0xFFE53E3E)]),
      _ThemeItem(BoardTheme.forest, 120, [Color(0xFF0A1A0A), Color(0xFF22C55E), Color(0xFFF59E0B)]),
      _ThemeItem(BoardTheme.neonArcade, 200, [Color(0xFF0A0A1A), Color(0xFF00FFFF), Color(0xFFFF00FF)]),
      _ThemeItem(BoardTheme.midnightSakura, 200, [Color(0xFF1A0A12), Color(0xFFFF6B9D), Color(0xFFB794F4)]),
      _ThemeItem(BoardTheme.obsidianGold, 300, [Color(0xFF0F0E09), Color(0xFFFFD700), Color(0xFFC0C0C0)]),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.border)),
              ),
              child: Row(
                children: [
                  Text(
                    context.l10n.shop,
                    style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.w700,
                      fontSize: AppTypography.title,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s6),
                    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppTheme.amber),
                        ),
                        const SizedBox(width: AppSpacing.s6),
                        Text(
                          context.l10n.countValue(coins.value),
                          style: GoogleFonts.jetBrainsMono(
                            fontWeight: FontWeight.w700,
                            fontSize: AppTypography.bodySmall,
                            color: AppTheme.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s16),
                children: [
                  // Remove Ads banner
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s18),
                    margin: const EdgeInsets.only(bottom: AppSpacing.s20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [xColor.withValues(alpha: 0.13), oColor.withValues(alpha: 0.13)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: xColor.withValues(alpha: 0.27)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.removeAds,
                                style: GoogleFonts.spaceGrotesk(
                                  fontWeight: FontWeight.w700,
                                  fontSize: AppTypography.bodyLarge,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s2),
                              Text(
                                context.l10n.removeAdsDescription,
                                style: GoogleFonts.spaceGrotesk(
                                  fontSize: AppTypography.label,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s10),
                          decoration: BoxDecoration(color: xColor, borderRadius: BorderRadius.circular(10)),
                          child: Text(
                            context.l10n.prototypeRemoveAdsPrice,
                            style: GoogleFonts.spaceGrotesk(
                              fontWeight: FontWeight.w700,
                              fontSize: AppTypography.bodySmall,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Themes section
                  Text(
                    context.l10n.themes,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: AppTypography.labelSmall,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                      letterSpacing: AppTypography.tabTracking,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 0.85,
                    crossAxisSpacing: AppSpacing.s12,
                    mainAxisSpacing: AppSpacing.s12,
                    children: themes.map((t) {
                      final isOwned = owned.value.contains(t.theme);
                      return Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            // Preview
                            Expanded(
                              child: Container(
                                color: t.colors[0],
                                child: Center(
                                  child: CustomPaint(
                                    size: const Size(60, 60),
                                    painter: _ThemePreviewPainter(xColor: t.colors[1], oColor: t.colors[2]),
                                  ),
                                ),
                              ),
                            ),
                            // Info
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.s12,
                                AppSpacing.s8,
                                AppSpacing.s12,
                                AppSpacing.s10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      t.theme.label(context.l10n),
                                      style: GoogleFonts.spaceGrotesk(
                                        fontWeight: FontWeight.w600,
                                        fontSize: AppTypography.label,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isOwned)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.s8,
                                        vertical: AppSpacing.s3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.success.withValues(alpha: 0.13),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        context.l10n.owned,
                                        style: GoogleFonts.spaceGrotesk(
                                          fontSize: AppTypography.caption,
                                          color: AppTheme.success,
                                        ),
                                      ),
                                    )
                                  else
                                    GestureDetector(
                                      onTap: t.price != null && coins.value >= t.price!
                                          ? () {
                                              coins.value -= t.price!;
                                              owned.value = {...owned.value, t.theme};
                                            }
                                          : null,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.s10,
                                          vertical: AppSpacing.s4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.amber.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppTheme.amber.withValues(alpha: 0.33)),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: AppTheme.amber,
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.s4),
                                            Text(
                                              context.l10n.countValue(t.price!),
                                              style: GoogleFonts.jetBrainsMono(
                                                fontSize: AppTypography.labelSmall,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.amber,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const BottomNavWidget(active: NavTab.shop),
          ],
        ),
      ),
    );
  }
}

class _ThemeItem {
  final BoardTheme theme;
  final int? price;
  final List<Color> colors;

  const _ThemeItem(this.theme, this.price, this.colors);
}

class _ThemePreviewPainter extends CustomPainter {
  final Color xColor;
  final Color oColor;

  const _ThemePreviewPainter({required this.xColor, required this.oColor});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), gridPaint);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), gridPaint);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), gridPaint);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), gridPaint);

    final xPaint = Paint()
      ..color = xColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(6, 6), const Offset(14, 14), xPaint);
    canvas.drawLine(const Offset(14, 6), const Offset(6, 14), xPaint);

    canvas.drawCircle(
      Offset(size.width - 10, 10),
      5,
      Paint()
        ..color = oColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ThemePreviewPainter old) => false;
}
