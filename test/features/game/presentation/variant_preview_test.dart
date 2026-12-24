import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/presentation/widgets/variant_preview.dart';

late SharedPreferences _prefs;

final _painted = find.descendant(of: find.byType(VariantPreview), matching: find.byType(CustomPaint));

Widget _preview(
  GameVariant variant, {
  bool reducedMotion = false,
  bool ticking = true,
  Size size = const Size(120, 80),
}) => ProviderScope(
  overrides: [sharedPreferencesProvider.overrideWithValue(_prefs)],
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: TickerMode(
        enabled: ticking,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: VariantPreview(variant: variant),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _prefs = await SharedPreferences.getInstance();
  });

  for (final variant in GameVariant.values) {
    group(variant.name, () {
      testWidgets('loops as a square that fills its box, and stays out of semantics', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_preview(variant));
        expect(tester.getSize(_painted), const Size(80, 80));
        // Through more than one loop, with no errors.
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 450));
        }
        expect(tester.takeException(), isNull);
        expect(tester.hasRunningAnimations, isTrue);
        expect(
          tester.getSemantics(find.byType(VariantPreview)).getSemanticsData().label,
          isEmpty,
          reason: 'decorative',
        );
        handle.dispose();
      });

      testWidgets('reduced motion: one still frame, no animation', (tester) async {
        await tester.pumpWidget(_preview(variant, reducedMotion: true, size: const Size(200, 300)));
        expect(tester.hasRunningAnimations, isFalse);
        expect(tester.getSize(_painted), const Size(200, 200));
      });

      testWidgets('pauses with TickerMode', (tester) async {
        await tester.pumpWidget(_preview(variant, ticking: false));
        expect(tester.hasRunningAnimations, isFalse);
      });
    });
  }
}
