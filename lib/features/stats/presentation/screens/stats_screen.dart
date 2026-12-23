import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/achievements_link.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/tab_header.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_icon_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

part 'stats_screen_parts/empty_stats.dart';
part 'stats_screen_parts/match_row.dart';
part 'stats_screen_parts/stat_tile.dart';
part 'stats_screen_parts/win_rate_card.dart';

/// The Me tab: level and achievements, results, and the way to Settings.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(onlineResultsSyncProvider);
    final l10n = context.l10n;
    final matches = ref.watch(matchHistoryProvider).value ?? const <MatchSummary>[];
    final wins = matches.where((m) => m.outcome == MatchOutcome.win).length;
    final losses = matches.where((m) => m.outcome == MatchOutcome.loss).length;
    final draws = matches.length - wins - losses;
    final winRate = matches.isEmpty ? 0 : (wins / matches.length * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            TabHeader(
              title: l10n.me,
              action: StickerIconButton(
                icon: Icons.settings_rounded,
                label: l10n.settings,
                onTap: () => unawaited(context.push<void>('/settings')),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  AppSpacing.s20 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const AchievementsLink(),
                  const SizedBox(height: AppSpacing.s16),
                  if (matches.isEmpty)
                    const _EmptyStats()
                  else ...[
                    _WinRateCard(percent: winRate),
                    const SizedBox(height: AppSpacing.s8),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(label: l10n.gamesPlayed, value: matches.length, color: Colors.white),
                        ),
                        const SizedBox(width: AppSpacing.s14),
                        Expanded(
                          child: _StatTile(label: l10n.wins, value: wins, color: AppTheme.teal),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(label: l10n.losses, value: losses, color: AppTheme.pink),
                        ),
                        const SizedBox(width: AppSpacing.s14),
                        Expanded(
                          child: _StatTile(label: l10n.draws, value: draws, color: AppTheme.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      l10n.recentMatches.toUpperCase(),
                      style: AppTypography.style(
                        AppTypography.label,
                        weight: FontWeight.w600,
                        color: AppTheme.muted,
                        letterSpacing: AppTypography.tabTracking,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s10),
                    // The store keeps 100; the list shows the latest 20.
                    for (final m in matches.take(20)) _MatchRow(match: m),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
