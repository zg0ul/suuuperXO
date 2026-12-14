import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/achievements_route.dart';
import 'package:suuuperxo/app/game_params.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/features/puzzles/presentation/widgets/daily_puzzle_link.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/backdrop_blob.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/tab_chip.dart';

part 'home_screen_parts/action_tile.dart';
part 'home_screen_parts/hero.dart';
part 'home_screen_parts/how_to_play_link.dart';

class HomeScreen extends HookConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final timeControl = useState(const TimeControl.untimed());

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: Stack(
        children: [
          const BackdropBlob(alignment: Alignment(-1.5, -0.55), color: AppTheme.teal),
          const BackdropBlob(alignment: Alignment(1.6, -0.05), color: AppTheme.pink),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s24, AppSpacing.s20, AppSpacing.s16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.s40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          LevelBadge(onTap: () => unawaited(context.push<void>(AchievementsRoute.path))),
                          const Spacer(),
                          CoinPill(onTap: () => context.go('/locker')),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: LogoWidget(size: LogoSize.lg),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        l10n.ultimateStrategyTag,
                        style: AppTypography.style(
                          AppTypography.label,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                          letterSpacing: AppTypography.wordmarkTracking,
                        ),
                      ),
                      const Wrap(alignment: WrapAlignment.center, children: [_HowToPlayLink(), DailyPuzzleLink()]),
                      const SizedBox(height: AppSpacing.s8),
                      const _Hero(),
                      const SizedBox(height: AppSpacing.s28),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        children: [
                          for (final m in [
                            (const TimeControl.untimed(), l10n.classic),
                            (TimeControl.speed, l10n.speed),
                          ])
                            TabChip(
                              label: m.$2,
                              selected: timeControl.value == m.$1,
                              onTap: () => timeControl.value = m.$1,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s20),
                      StickerButton(
                        label: l10n.playVsBot,
                        onPressed: () => unawaited(
                          context.push<void>('/setup', extra: SetupParams(timeControl: timeControl.value, vsBot: true)),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionTile(
                              icon: Icons.group_rounded,
                              label: l10n.withAFriend,
                              color: AppTheme.pink,
                              onTap: () => unawaited(
                                context.push<void>(
                                  '/play-together',
                                  extra: PlayTogetherParams(timeControl: timeControl.value),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s14),
                          Expanded(
                            child: _ActionTile(
                              icon: Icons.phone_android_rounded,
                              label: l10n.passAndPlay,
                              color: AppTheme.periwinkle,
                              onTap: () => unawaited(
                                context.push<void>('/setup', extra: SetupParams(timeControl: timeControl.value)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
