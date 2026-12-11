import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/shared/widgets/bottom_nav_widget.dart';

/// Hosts the tab screens under one persistent [BottomNavWidget], so switching tabs
/// animates the selection instead of rebuilding a fresh bar with each screen.
class NavShell extends StatelessWidget {
  const NavShell({super.key, required this.active, required this.child});

  final NavTab active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.canvas,
      child: Column(
        children: [
          // The bar owns the bottom inset, so tab screens must not pad for it again.
          Expanded(
            child: MediaQuery.removePadding(context: context, removeBottom: true, child: child),
          ),
          // ponytail: labels stay at 1x like native tab bars; screen readers still get full labels.
          MediaQuery.withNoTextScaling(child: BottomNavWidget(active: active)),
        ],
      ),
    );
  }
}
