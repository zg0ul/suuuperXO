import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/shared/widgets/light_surface.dart';

/// The space around a match board, in the equipped theme: the theme owns the whole screen, not just the board.
///
/// On a light theme the mascots and side marks in here wear the board marks: the usual chrome colours are tuned for
/// the dark app surfaces and would fade on a light screen. Disabled buttons turn pale (see [LightSurface]), and the
/// status bar's clock and icons turn dark there too.
class MatchSurface extends ConsumerWidget {
  const MatchSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(equippedBoardThemeProvider);
    final light = theme.screenIsLight;
    final content = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        // Android reads the icon brightness, iOS the bar's.
        statusBarIconBrightness: light ? Brightness.dark : Brightness.light,
        statusBarBrightness: light ? Brightness.light : Brightness.dark,
      ),
      child: ColoredBox(color: theme.screen, child: child),
    );
    if (!light) return content;
    return ProviderScope(
      overrides: [accentColorsProvider.overrideWithValue(ref.watch(markColorsProvider))],
      child: LightSurface(child: content),
    );
  }
}
