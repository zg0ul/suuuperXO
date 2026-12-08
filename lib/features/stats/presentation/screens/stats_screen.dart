import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'stats_screen_parts/win_ring.dart';
part 'stats_screen_parts/stat_card.dart';
part 'stats_screen_parts/match_row.dart';
part 'stats_screen_parts/empty_stats.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(onlineResultsSyncProvider);
    final marks = ref.watch(markColorsProvider);
    final xColor = marks.x;
    final oColor = marks.o;
    final matches = ref.watch(matchHistoryProvider).value ?? const <MatchSummary>[];
    final wins = matches.where((m) => m.outcome == MatchOutcome.win).length;
    final losses = matches.where((m) => m.outcome == MatchOutcome.loss).length;
    final draws = matches.length - wins - losses;
    final winRate = matches.isEmpty ? 0 : (wins / matches.length * 100).round();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s16, AppSpacing.s20, AppSpacing.s16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.border)),
              ),
              child: Row(
                children: [
                  Text(
                    context.l10n.stats,
                    style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.w700,
                      fontSize: AppTypography.title,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: matches.isEmpty
                  ? const _EmptyStats()
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.s20),
                      children: [
                        Center(
                          child: _WinRing(pct: winRate, color: xColor),
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          childAspectRatio: 1.6,
                          crossAxisSpacing: AppSpacing.s10,
                          mainAxisSpacing: AppSpacing.s10,
                          children: [
                            _StatCard(
                              label: context.l10n.gamesPlayed,
                              val: matches.length,
                              color: AppTheme.textPrimary,
                            ),
                            _StatCard(label: context.l10n.wins, val: wins, color: xColor),
                            _StatCard(label: context.l10n.losses, val: losses, color: oColor),
                            _StatCard(label: context.l10n.draws, val: draws, color: AppTheme.textSecondary),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Text(
                          context.l10n.recentMatches,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: AppTypography.label,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s10),
                        // ponytail: store keeps 100; the list shows the latest 20
                        for (final m in matches.take(20)) _MatchRow(match: m, xColor: xColor, oColor: oColor),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final int pct;
  final Color color;

  const _RingPainter({required this.pct, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const r = 28.0;
    const strokeWidth = 5.0;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke,
    );

    final sweep = (pct / 100) * 3.14159 * 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -3.14159 / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.pct != pct || old.color != color;
}
