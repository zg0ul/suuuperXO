import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/board_theme.dart';
import 'package:suuuperxo/shared/widgets/avatar_widget.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'settings_screen_parts/section.dart';
part 'settings_screen_parts/toggle.dart';

class SettingsScreen extends HookConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final xColor = settings.xColor;
    final theme = useState(BoardTheme.defaultDark);

    const themes = [BoardTheme.defaultDark, BoardTheme.arcticWhite, BoardTheme.forest, BoardTheme.neonArcade];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          SafeArea(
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
                        context.l10n.settings,
                        style: GoogleFonts.spaceGrotesk(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.title,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s16),
                    children: [
                      _Section(
                        title: context.l10n.sound,
                        children: [
                          _Toggle(
                            label: context.l10n.soundEffects,
                            value: settings.sfx,
                            onChanged: (_) => notifier.toggleSfx(),
                            color: xColor,
                          ),
                          _Toggle(
                            label: context.l10n.music,
                            value: settings.music,
                            onChanged: (_) => notifier.toggleMusic(),
                            color: xColor,
                          ),
                          _Toggle(
                            label: context.l10n.haptics,
                            value: settings.haptics,
                            onChanged: (_) => notifier.toggleHaptics(),
                            color: xColor,
                            last: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      _Section(
                        title: context.l10n.gameplay,
                        children: [
                          _Toggle(
                            label: context.l10n.showValidMoveHints,
                            value: settings.showHints,
                            onChanged: (_) => notifier.toggleHints(),
                            color: xColor,
                          ),
                          _Toggle(
                            label: context.l10n.roundedBoardStyle,
                            value: settings.roundedBoards,
                            onChanged: (_) => notifier.toggleRounded(),
                            color: xColor,
                            last: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      _Section(
                        title: context.l10n.appearance,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.theme,
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: AppTypography.bodySmall,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.s10),
                                SizedBox(
                                  height: AppSpacing.s80,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: themes.length,
                                    separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s10),
                                    itemBuilder: (_, i) {
                                      final t = themes[i];
                                      final selected = theme.value == t;
                                      final bgColors = [
                                        AppTheme.bg,
                                        const Color(0xFFF0F4FF),
                                        const Color(0xFF0A1A0A),
                                        const Color(0xFF0A0A1A),
                                      ];
                                      return GestureDetector(
                                        onTap: () => theme.value = t,
                                        child: Column(
                                          children: [
                                            Container(
                                              width: 64,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: bgColors[i],
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: selected ? xColor : Colors.white.withValues(alpha: 0.12),
                                                  width: 2,
                                                ),
                                              ),
                                              child: const Center(
                                                child: Icon(Icons.grid_3x3_outlined, color: Colors.white30, size: 20),
                                              ),
                                            ),
                                            const SizedBox(height: AppSpacing.s4),
                                            SizedBox(
                                              width: AppSpacing.s64,
                                              child: Text(
                                                t.label(context.l10n),
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.spaceGrotesk(
                                                  fontSize: AppTypography.badge,
                                                  color: selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _Toggle(
                            label: context.l10n.colorBlindMode,
                            value: false,
                            onChanged: (_) {},
                            color: xColor,
                            last: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      _Section(
                        title: context.l10n.account,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
                            child: Row(
                              children: [
                                const AvatarWidget(seed: 2, size: 40),
                                const SizedBox(width: AppSpacing.s12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.l10n.playerOne,
                                      style: GoogleFonts.spaceGrotesk(
                                        fontWeight: FontWeight.w600,
                                        fontSize: AppTypography.body,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      context.l10n.editProfile,
                                      style: GoogleFonts.spaceGrotesk(
                                        fontSize: AppTypography.labelSmall,
                                        color: xColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: AppTheme.border)),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
                            child: Row(
                              children: [
                                Text(
                                  context.l10n.signInWithGoogle,
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: AppTypography.bodySmall,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '›',
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: AppTypography.titleSmall,
                                    color: AppTheme.textSecondary.withValues(alpha: 0.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      _Section(
                        title: context.l10n.about,
                        children: [
                          for (final entry in [
                            (context.l10n.version, context.l10n.prototypeVersion),
                            (context.l10n.rateTheApp, '⭐⭐⭐⭐⭐'),
                            (context.l10n.privacyPolicy, '›'),
                            (context.l10n.contact, '›'),
                          ])
                            Container(
                              decoration: const BoxDecoration(
                                border: Border(bottom: BorderSide(color: AppTheme.border)),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
                              child: Row(
                                children: [
                                  Text(
                                    entry.$1,
                                    style: GoogleFonts.spaceGrotesk(
                                      fontSize: AppTypography.bodySmall,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    entry.$2,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: AppTypography.label,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const BottomNavWidget(active: NavTab.settings),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
