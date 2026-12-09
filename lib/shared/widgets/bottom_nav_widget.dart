import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';

part 'bottom_nav_widget_parts/nav_item.dart';
part 'bottom_nav_widget_parts/play_item.dart';

enum NavTab { home, stats, play, locker, settings }

/// Five-slot game navigation bar: Home, Stats, a raised yellow PLAY sticker, Locker, Settings.
class BottomNavWidget extends ConsumerWidget {
  final NavTab active;

  const BottomNavWidget({super.key, required this.active});

  static const _barHeight = AppSpacing.s80 + AppSpacing.s4;
  // How far the Play sticker rises above the bar.
  static const _playRise = AppSpacing.s20 + AppSpacing.s2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Zero when the screen already wraps the bar in a SafeArea, so it never double-pads.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    void go(NavTab tab, void Function() navigate, {bool haptic = true}) {
      if (tab == active) return;
      if (haptic) ref.read(hapticsProvider).select();
      navigate();
    }

    Widget side(NavTab tab, String label, IconData icon, void Function() navigate) => Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: _playRise),
        child: _NavItem(label: label, icon: icon, active: active == tab, onTap: () => go(tab, navigate)),
      ),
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
                color: AppTheme.ink,
                borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.s28)),
              ),
            ),
          ),
          Positioned.fill(
            bottom: bottomInset,
            child: Row(
              children: [
                side(NavTab.home, l10n.home, Icons.home_rounded, () => context.go('/home')),
                side(NavTab.stats, l10n.stats, Icons.bar_chart_rounded, () => context.go('/stats')),
                Expanded(
                  child: _PlayItem(
                    label: l10n.play,
                    active: active == NavTab.play,
                    onTap: () => go(NavTab.play, () => context.go('/modes'), haptic: false),
                  ),
                ),
                side(NavTab.locker, l10n.locker, Icons.lock_rounded, () => context.go('/locker')),
                side(NavTab.settings, l10n.settings, Icons.settings_rounded, () => context.go('/settings')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
