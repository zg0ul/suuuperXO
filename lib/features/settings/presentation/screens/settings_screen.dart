import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'settings_screen_parts/section.dart';
part 'settings_screen_parts/toggle.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final xColor = settings.xColor;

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
                        title: context.l10n.about,
                        children: [
                          for (final entry in [(context.l10n.version, context.l10n.prototypeVersion)])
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
