import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'bottom_nav_widget_parts/nav_item.dart';
part 'bottom_nav_widget_parts/play_item.dart';
part 'bottom_nav_widget_parts/play_mark_painter.dart';

enum NavTab { home, stats, play, shop, settings }

/// Five-slot game navigation bar with a raised, brand-marked Play action in the centre.
class BottomNavWidget extends ConsumerWidget {
  final NavTab active;

  const BottomNavWidget({super.key, required this.active});

  static const _barHeight = AppSpacing.s64;
  // Play square (56) + gap (4) sits above the label row, so the label baseline matches the side tabs.
  static const _playRise = AppSpacing.s32;
  // Side tabs stay centred in the same 78pt band as before the bar grew.
  static const _sideTop = _playRise - AppSpacing.s14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final xColor = ref.watch(markColorsProvider).x;
    final l10n = context.l10n;
    // Zero when the screen already wraps the bar in a SafeArea, so it never double-pads.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    void go(NavTab tab, String path) {
      if (tab == active) return;
      ref.read(hapticsProvider).select();
      context.go(path);
    }

    _NavItem side(NavTab tab, String label, IconData icon, VoidCallback onTap) =>
        _NavItem(label: label, icon: icon, active: active == tab, color: xColor, onTap: onTap);

    Widget sideSlot(Widget child) => Padding(
      padding: const EdgeInsets.only(top: _sideTop),
      child: child,
    );

    return SizedBox(
      height: _barHeight + _playRise + bottomInset,
      child: Stack(
        children: [
          Positioned(
            left: AppSpacing.none,
            right: AppSpacing.none,
            bottom: AppSpacing.none,
            height: _barHeight + bottomInset,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
            ),
          ),
          Positioned.fill(
            bottom: bottomInset,
            child: Row(
              children: [
                Expanded(
                  child: sideSlot(side(NavTab.home, l10n.home, Icons.home_rounded, () => go(NavTab.home, '/home'))),
                ),
                Expanded(
                  child: sideSlot(
                    side(NavTab.stats, l10n.stats, Icons.show_chart_rounded, () => go(NavTab.stats, '/stats')),
                  ),
                ),
                Expanded(
                  child: _PlayItem(
                    label: l10n.play,
                    active: active == NavTab.play,
                    color: xColor,
                    onTap: () => go(NavTab.play, '/modes'),
                  ),
                ),
                Expanded(
                  child: sideSlot(
                    side(NavTab.shop, l10n.shop, Icons.shopping_bag_outlined, () => go(NavTab.shop, '/shop')),
                  ),
                ),
                Expanded(
                  child: sideSlot(
                    side(
                      NavTab.settings,
                      l10n.settings,
                      Icons.settings_outlined,
                      () => go(NavTab.settings, '/settings'),
                    ),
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
