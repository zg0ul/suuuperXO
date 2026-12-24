import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/shared/widgets/status_tag.dart';
import 'package:suuuperxo/shared/widgets/sticker_button.dart';
import 'package:suuuperxo/shared/widgets/sticker_card.dart';
import 'package:suuuperxo/shared/widgets/sticker_progress_bar.dart';
import 'package:suuuperxo/shared/widgets/sticker_toggle.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('StickerButton fires onPressed, drops on press and exposes button semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await _pump(tester, StickerButton(label: 'Play vs Bot', onPressed: () => taps++));

    expect(
      tester.getSemantics(find.bySemanticsLabel('Play vs Bot')),
      matchesSemantics(label: 'Play vs Bot', isButton: true, hasTapAction: true, hasEnabledState: false),
    );

    final face = find.text('Play vs Bot');
    final restTop = tester.getTopLeft(face).dy;
    final gesture = await tester.startGesture(tester.getCenter(find.text('Play vs Bot')));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(face).dy, greaterThan(restTop));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.getTopLeft(face).dy, restTop);
    semantics.dispose();
  });

  testWidgets('pressing a card moves only its face, with or without a fixed height', (tester) async {
    for (final height in [null, 60.0]) {
      await _pump(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StickerCard(height: height, onTap: () {}, child: const Text('Press me')),
            const Text('Below'),
          ],
        ),
      );
      final face = find.descendant(of: find.byType(StickerCard), matching: find.byType(DecoratedBox)).first;
      final restFace = tester.getRect(face);
      final restBelow = tester.getTopLeft(find.text('Below'));
      final gesture = await tester.startGesture(tester.getCenter(find.text('Press me')));
      await tester.pumpAndSettle();
      expect(tester.getRect(face), restFace.translate(0, AppSticker.pressDrop), reason: 'height $height');
      expect(tester.getTopLeft(find.text('Below')), restBelow, reason: 'height $height');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(face), restFace, reason: 'height $height');
    }
  });

  testWidgets('StickerButton without onPressed is inert', (tester) async {
    await _pump(tester, const StickerButton(label: 'Locked', onPressed: null));
    await tester.tap(find.text('Locked'));
    await tester.pump();
    expect(find.text('Locked'), findsOneWidget);
  });

  testWidgets('StickerButton shrinks long labels instead of overflowing at 1.3x text on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      MediaQuery(
        data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(1.3)),
        child: StickerButton(label: 'A very long button label that cannot fit', onPressed: () {}),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('StickerToggle reports toggled state and flips on tap', (tester) async {
    final semantics = tester.ensureSemantics();
    var value = false;
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => StickerToggle(value: value, onChanged: (v) => setState(() => value = v)),
      ),
    );
    await tester.tap(find.byType(StickerToggle));
    await tester.pumpAndSettle();
    expect(value, isTrue);
    expect(
      tester.getSemantics(find.byType(StickerToggle)),
      matchesSemantics(hasToggledState: true, isToggled: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('StatusTag and StickerProgressBar render their content', (tester) async {
    await _pump(
      tester,
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusTag(label: 'Equipped', kind: TagKind.equipped),
          SizedBox(width: 200, child: StickerProgressBar(value: 0.5, label: Text('3/6'))),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Equipped'), findsOneWidget);
    expect(find.text('3/6'), findsOneWidget);
  });
}
