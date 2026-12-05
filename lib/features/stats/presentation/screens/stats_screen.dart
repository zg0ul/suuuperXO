import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/shared/widgets/avatar_widget.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'stats_screen_parts/win_ring.dart';
part 'stats_screen_parts/stat_card.dart';
part 'stats_screen_parts/match_row.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;

    const stats = (played: 47, wins: 31, losses: 16, streak: 4, boards: 203, avgTurns: 28);
    final winRate = (stats.wins / stats.played * 100).round();
    const history = [1, 0, 1, 1, 0, 1, 1, 1, 0, 1]; // 1=win, 0=loss
    final matches = [
      (name: context.l10n.botHard, won: true, turns: 24, date: context.l10n.today),
      (name: context.l10n.alexK, won: false, turns: 31, date: context.l10n.yesterday),
      (name: context.l10n.botMedium, won: true, turns: 19, date: context.l10n.apr21),
      (name: context.l10n.samP, won: true, turns: 27, date: context.l10n.apr20),
      (name: context.l10n.botImpossible, won: false, turns: 38, date: context.l10n.apr19),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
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
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.s20),
                children: [
                  // Profile + win ring
                  Row(
                    children: [
                      AvatarWidget(seed: 2, size: 60, showRing: true, ringColor: xColor),
                      const SizedBox(width: AppSpacing.s20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.playerOne,
                              style: GoogleFonts.spaceGrotesk(
                                fontWeight: FontWeight.w700,
                                fontSize: AppTypography.title,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s2),
                            Text(
                              context.l10n.strategistLevel8,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: AppTypography.label,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _WinRing(pct: winRate, color: xColor),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s24),

                  // Stats grid
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.6,
                    crossAxisSpacing: AppSpacing.s10,
                    mainAxisSpacing: AppSpacing.s10,
                    children: [
                      _StatCard(label: context.l10n.gamesPlayed, val: stats.played, color: AppTheme.textPrimary),
                      _StatCard(label: context.l10n.wins, val: stats.wins, color: xColor),
                      _StatCard(label: context.l10n.losses, val: stats.losses, color: oColor),
                      _StatCard(label: context.l10n.winStreak, val: stats.streak, color: AppTheme.amber),
                      _StatCard(label: context.l10n.boardsCaptured, val: stats.boards, color: AppTheme.textPrimary),
                      _StatCard(label: context.l10n.avgTurns, val: stats.avgTurns, color: AppTheme.textPrimary),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s24),

                  // Win/loss chart
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.last10Games,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: AppTypography.label,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        SizedBox(
                          height: AppSpacing.s48,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final r in history)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                                    child: FractionallySizedBox(
                                      alignment: Alignment.bottomCenter,
                                      heightFactor: r == 1 ? 1.0 : 0.6,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: (r == 1 ? xColor : oColor).withValues(alpha: 0.8),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s6),
                        Row(
                          children: [
                            Text(
                              context.l10n.tenGamesAgo,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: AppTypography.badge,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              context.l10n.latest,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: AppTypography.badge,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),

                  // Recent matches
                  Text(
                    context.l10n.recentMatches,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: AppTypography.label,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s10),
                  for (int i = 0; i < matches.length; i++) ...[
                    _MatchRow(match: matches[i], avatarSeed: i + 1, xColor: xColor, oColor: oColor),
                  ],
                ],
              ),
            ),

            const BottomNavWidget(active: NavTab.stats),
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
