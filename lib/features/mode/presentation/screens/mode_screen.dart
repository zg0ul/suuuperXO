import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

class ModeScreen extends ConsumerWidget {
  const ModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final xColor = ref.watch(appSettingsProvider).xColor;

    final modes = [
      _ModeData(
        mode: GameMode.classic,
        label: context.l10n.classic,
        icon: Icons.grid_4x4_outlined,
        desc: context.l10n.classicDescription,
        soon: false,
      ),
      _ModeData(
        mode: GameMode.speed,
        label: context.l10n.speed,
        icon: Icons.timer_outlined,
        desc: context.l10n.speedDescription,
        soon: false,
      ),
      _ModeData(
        mode: GameMode.wild,
        label: context.l10n.wild,
        icon: Icons.bolt_outlined,
        desc: context.l10n.wildDescription,
        soon: false,
      ),
      _ModeData(
        mode: GameMode.tournament,
        label: context.l10n.tournament,
        icon: Icons.emoji_events_outlined,
        desc: context.l10n.tournamentDescription,
        soon: true,
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.04),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.none),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.go('/home'),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary, size: 16),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Text(
                        context.l10n.selectMode,
                        style: GoogleFonts.spaceGrotesk(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.title,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                    child: GridView.count(
                      crossAxisCount: 2,
                      childAspectRatio: 0.9,
                      crossAxisSpacing: AppSpacing.s12,
                      mainAxisSpacing: AppSpacing.s12,
                      children: modes.map((m) {
                        return GestureDetector(
                          onTap: m.soon ? null : () => context.go('/setup', extra: SetupParams(mode: m.mode)),
                          child: Stack(
                            children: [
                              AnimatedOpacity(
                                opacity: m.soon ? 0.5 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.s16,
                                    AppSpacing.s20,
                                    AppSpacing.s16,
                                    AppSpacing.s20,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: xColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(m.icon, color: xColor, size: 24),
                                      ),
                                      const SizedBox(height: AppSpacing.s10),
                                      Text(
                                        m.label,
                                        style: GoogleFonts.spaceGrotesk(
                                          fontWeight: FontWeight.w700,
                                          fontSize: AppTypography.titleSmall,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.s4),
                                      Text(
                                        m.desc,
                                        style: GoogleFonts.spaceGrotesk(
                                          fontSize: AppTypography.labelSmall,
                                          color: AppTheme.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (m.soon)
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.s8,
                                      vertical: AppSpacing.s3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.amber.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AppTheme.amber.withValues(alpha: 0.33)),
                                    ),
                                    child: Text(
                                      context.l10n.comingSoon,
                                      style: GoogleFonts.spaceGrotesk(
                                        fontSize: AppTypography.badge,
                                        color: AppTheme.amber,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: AppTypography.badgeTracking,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                const BottomNavWidget(active: NavTab.play),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeData {
  final GameMode mode;
  final String label;
  final IconData icon;
  final String desc;
  final bool soon;

  const _ModeData({
    required this.mode,
    required this.label,
    required this.icon,
    required this.desc,
    required this.soon,
  });
}
