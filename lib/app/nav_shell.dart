import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_today.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

/// Hosts the tab screens under one persistent [BottomNavWidget], so switching tabs animates the selection instead of
/// rebuilding a fresh bar with each screen.
///
/// Tabs run behind the bar, so nothing is cut off above its rounded corners. The bar's height reaches them as the
/// bottom `MediaQuery` padding: a tab must not use a bottom `SafeArea`, and must add that padding to its scroll view.
class NavShell extends ConsumerWidget {
  const NavShell({super.key, required this.active, required this.child});

  final NavTab active;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      extendBody: true,
      body: child,
      // Labels stay at 1x like native tab bars; screen readers still get full labels.
      bottomNavigationBar: MediaQuery.withNoTextScaling(
        child: BottomNavWidget(active: active, puzzleWaiting: !ref.watch(todayPuzzleDoneProvider)),
      ),
    );
  }
}
