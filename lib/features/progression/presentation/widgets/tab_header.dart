import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/features/progression/presentation/widgets/coin_pill.dart';

/// The top row of every tab: a title (or [leading]) and the coins. One widget with one fixed height, so the coins
/// stay put while the player moves between tabs.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, this.title, this.leading, this.action, this.coinsOpenLocker = true})
    : assert(title != null || leading != null);

  final String? title;
  final Widget? leading;

  /// Sits before the coins, never after them, so it cannot push them sideways.
  final Widget? action;
  final bool coinsOpenLocker;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s20, AppSpacing.s12, AppSpacing.s20, AppSpacing.s8),
      child: SizedBox(
        height: AppSpacing.s48,
        child: Row(
          spacing: AppSpacing.s10,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child:
                    leading ??
                    Semantics(
                      header: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          title!,
                          style: AppTypography.style(
                            AppTypography.headlineLarge,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
              ),
            ),
            ?action,
            CoinPill(onTap: coinsOpenLocker ? () => context.go('/locker') : null),
          ],
        ),
      ),
    );
  }
}
