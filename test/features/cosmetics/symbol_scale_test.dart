import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';

const _size = 100.0;

/// Fraction of the requested square that the painted mark spans (longest side of its pixel bounds).
Future<double> _coverage(WidgetTester tester, String styleId, Player player) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: const ValueKey('mark'),
            child: SizedBox.square(
              dimension: _size,
              child: SymbolView(player: player, styleId: styleId, size: _size, color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
  late double fraction;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('mark')));
    final image = await boundary.toImage();
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (data.getUint8((y * image.width + x) * 4 + 3) > 16) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    fraction = ((maxX - minX + 1) > (maxY - minY + 1) ? (maxX - minX + 1) : (maxY - minY + 1)) / image.width;
  });
  return fraction;
}

void main() {
  for (final player in Player.values) {
    testWidgets('every symbol style fills a similar share of its size (${player.name})', (tester) async {
      final shares = <String, double>{};
      for (final style in cosmeticsIn(CosmeticCategory.symbolStyle)) {
        shares[style.id] = await _coverage(tester, style.id, player);
      }
      for (final MapEntry(:key, :value) in shares.entries) {
        expect(value, inInclusiveRange(0.7, 1.0), reason: '$key covers ${(value * 100).round()}% of its size');
      }
      final spread = shares.values.reduce((a, b) => a > b ? a : b) / shares.values.reduce((a, b) => a < b ? a : b);
      expect(spread, lessThan(1.35), reason: 'coverage per style: $shares');
    });
  }
}
