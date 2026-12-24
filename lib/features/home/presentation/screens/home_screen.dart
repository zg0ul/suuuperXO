import 'dart:async';
import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/achievements_route.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/mode/presentation/widgets/mode_card.dart';
import 'package:suuuperxo/features/mode/presentation/widgets/play_actions.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/level_badge.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/tab_header.dart';
import 'package:suuuperxo/features/puzzles/presentation/widgets/daily_puzzle_card.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/backdrop_blob.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/speech_bubble.dart';

part 'home_screen_parts/hero.dart';
part 'home_screen_parts/how_to_play_link.dart';

/// The Play tab: the one place that starts a game. Today's puzzle, the picked mode, then who to play.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// The height everything needs with the big mascots, at normal text size. Below it (an ad on top, a small phone) the
  /// mascots shrink before any button goes behind the navbar.
  static const _roomyHeight = 623.0;

  @override
  Widget build(BuildContext context) {
    final bar = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: Stack(
        children: [
          const BackdropBlob(alignment: Alignment(-1.5, -0.55), color: AppTheme.teal),
          const BackdropBlob(alignment: Alignment(1.6, -0.05), color: AppTheme.pink),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                TabHeader(
                  leading: LevelBadge(
                    size: AppSpacing.s40,
                    onTap: () => unawaited(context.push<void>(AchievementsRoute.path)),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final height = math.max<double>(0, constraints.maxHeight - AppSpacing.s8 - bar);
                      final compact = height < MediaQuery.textScalerOf(context).scale(_roomyHeight);
                      return SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.s20,
                          AppSpacing.none,
                          AppSpacing.s20,
                          AppSpacing.s8 + bar,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: height),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: LogoWidget(size: compact ? LogoSize.md : LogoSize.lg),
                              ),
                              _Hero(compact: compact),
                              const SizedBox(height: AppSpacing.s8),
                              const DailyPuzzleCard(),
                              const SizedBox(height: AppSpacing.s10),
                              const ModeCard(),
                              const SizedBox(height: AppSpacing.s10),
                              const PlayActions(),
                              const _HowToPlayLink(),
                            ],
                          ),
                        ),
                      );
                    },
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
