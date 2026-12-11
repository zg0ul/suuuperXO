import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';

void main() {
  testWidgets('snackbars float as an ink-bordered sticker card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved'))),
              child: const Text('show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first,
    );
    expect(material.color, AppTheme.cardRaised);
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.side.color, AppTheme.ink);
    expect(shape.side.width, AppSticker.border);
    expect(shape.borderRadius, BorderRadius.circular(AppSticker.radiusSm));
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).behavior ?? AppTheme.theme.snackBarTheme.behavior,
      SnackBarBehavior.floating,
    );
  });
}
