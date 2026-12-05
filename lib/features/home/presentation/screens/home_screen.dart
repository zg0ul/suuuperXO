import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/shared/widgets/avatar_widget.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';
import 'package:suuuperxo/shared/widgets/pill_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'home_screen_parts/play_card.dart';

class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;
    final activeMode = useState<GameMode>(GameMode.classic);

    final modes = [
      (mode: GameMode.classic, label: context.l10n.classic, dimmed: false),
      (mode: GameMode.speed, label: context.l10n.speed, dimmed: false),
      (mode: GameMode.wild, label: context.l10n.wild, dimmed: false),
      (mode: GameMode.tournament, label: context.l10n.tournament, dimmed: true),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          const MetaBgWidget(opacity: 0.045),
          SafeArea(
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s16),
                  child: Row(
                    children: [
                      AvatarWidget(seed: 2, size: 40, showRing: true, ringColor: xColor),
                      const SizedBox(width: AppSpacing.s10),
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
                          Row(
                            children: [
                              const Icon(Icons.star, color: AppTheme.amber, size: 12),
                              const SizedBox(width: AppSpacing.s4),
                              Text(
                                context.l10n.countValue(1240),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: AppTypography.labelSmall,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => context.go('/settings'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.settings_outlined, color: AppTheme.textSecondary, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),

                // Hero logo
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                  child: Column(
                    children: [
                      const LogoWidget(size: LogoSize.lg),
                      const SizedBox(height: AppSpacing.s6),
                      Text(
                        context.l10n.ultimateStrategyTag,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: AppTypography.label,
                          color: AppTheme.textSecondary,
                          letterSpacing: AppTypography.wordmarkTracking,
                        ),
                      ),
                    ],
                  ),
                ),

                // Mode pills
                SizedBox(
                  height: AppSpacing.s40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                    children: modes.map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.s8),
                        child: PillWidget(
                          label: m.label,
                          active: activeMode.value == m.mode,
                          color: xColor,
                          dimmed: m.dimmed,
                          onTap: () => activeMode.value = m.mode,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.s20),

                // Play cards
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                    child: Column(
                      children: [
                        _PlayCard(
                          icon: Icons.people_outline,
                          title: context.l10n.playTogether,
                          subtitle: context.l10n.playTogetherDescription,
                          color: oColor,
                          onTap: () => unawaited(context.push<void>('/play-together', extra: activeMode.value)),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        _PlayCard(
                          icon: Icons.smart_toy_outlined,
                          title: context.l10n.playVsBot,
                          subtitle: context.l10n.practiceYourStrategy,
                          color: xColor,
                          onTap: () => context.go('/setup', extra: SetupParams(mode: activeMode.value, vsBot: true)),
                        ),
                      ],
                    ),
                  ),
                ),

                const BottomNavWidget(active: NavTab.home),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
