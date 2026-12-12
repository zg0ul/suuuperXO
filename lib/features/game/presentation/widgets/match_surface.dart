import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';

/// The space around a match board, in the equipped theme: the theme owns the whole screen, not just the board.
///
/// On a light theme the mascots and side marks in here wear the board marks: the usual chrome colours are tuned for
/// the dark app surfaces and would fade on a light screen.
class MatchSurface extends ConsumerWidget {
  const MatchSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(equippedBoardThemeProvider);
    final content = ColoredBox(color: theme.screen, child: child);
    if (!theme.screenIsLight) return content;
    return ProviderScope(
      overrides: [accentColorsProvider.overrideWithValue(ref.watch(markColorsProvider))],
      child: content,
    );
  }
}
