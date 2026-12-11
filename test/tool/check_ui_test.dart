import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_ui.dart';

void main() {
  test('detects extra widgets, raw copy, typography and spacing', () {
    final issues = _check(r'''
      class Screen extends StatelessWidget {
        Widget build(BuildContext context) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(spacing: 8, children: [
            Text('Ready for $player', style: GoogleFonts.spaceGrotesk(fontSize: 16)),
            SizedBox(height: 12),
            Text('Settings'),
          ]),
        );
      }
      class SecondWidget extends HookConsumerWidget {}
    ''');

    expect(
      issues.map((issue) => issue.rule),
      unorderedEquals([
        'one_widget_per_file',
        'localize_ui_copy',
        'localize_ui_copy',
        'use_typography_token',
        'use_spacing_token',
        'use_spacing_token',
        'use_spacing_token',
      ]),
    );
  });

  test('allows translated text, tokens, keys, navigation and state classes', () {
    final issues = _check(r'''
      class Screen extends ConsumerStatefulWidget {}
      class _ScreenState extends ConsumerState<Screen> {
        Widget build(BuildContext context) => Padding(
          key: ValueKey('board-$index'),
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: TextButton(
            onPressed: () => context.go('/home'),
            child: Text(context.l10n.settings, style: TextStyle(fontSize: AppTypography.body)),
          ),
        );
      }
    ''');

    expect(issues, isEmpty);
  });
}

List<UiIssue> _check(String source) =>
    checkUi('lib/features/game/presentation/example.dart', parseString(content: source).unit);
