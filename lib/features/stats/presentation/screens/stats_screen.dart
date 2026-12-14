import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/achievements_link.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';

part 'stats_screen_parts/empty_stats.dart';
part 'stats_screen_parts/match_row.dart';
part 'stats_screen_parts/stat_tile.dart';
part 'stats_screen_parts/win_rate_card.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(onlineResultsSyncProvider);
    final l10n = context.l10n;
    final character = ref.watch(loadoutProvider)[CosmeticCategory.character] ?? CosmeticIds.characterExo;
    final matches = ref.watch(matchHistoryProvider).value ?? const <MatchSummary>[];
    final wins = matches.where((m) => m.outcome == MatchOutcome.win).length;
    final losses = matches.where((m) => m.outcome == MatchOutcome.loss).length;
    final draws = matches.length - wins - losses;
    final winRate = matches.isEmpty ? 0 : (wins / matches.length * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.stats,
                      style: AppTypography.style(
                        AppTypography.headlineLarge,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  CharacterView(characterId: character, size: AppSpacing.s56),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s8),
              child: AchievementsLink(),
            ),
            Expanded(
              child: matches.isEmpty
                  ? const _EmptyStats()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s8, AppSpacing.s20, AppSpacing.s20),
                      children: [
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
                        // ponytail: store keeps 100; the list shows the latest 20
                        for (final m in matches.take(20)) _MatchRow(match: m),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
