import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/achievements_route.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/mode/presentation/widgets/mode_chips.dart';
import 'package:suuuperxo/features/mode/presentation/widgets/play_actions.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/features/puzzles/presentation/widgets/daily_puzzle_link.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/backdrop_blob.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';

part 'home_screen_parts/hero.dart';
part 'home_screen_parts/how_to_play_link.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                      const ModeChips(),
                      const SizedBox(height: AppSpacing.s20),
                      const PlayActions(),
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
