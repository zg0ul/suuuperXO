import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/cell.dart';
import 'package:suuuperxo/l10n/l10n.dart';

double _contrast(Color a, Color b) {
  final hi = a.computeLuminance() > b.computeLuminance() ? a : b;
  final lo = identical(hi, a) ? b : a;
  return (hi.computeLuminance() + 0.05) / (lo.computeLuminance() + 0.05);
}

Future<ProviderContainer> _container(Map<String, Object> prefsValues) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('catalog', () {
    test('ids are unique and carry their category prefix', () {
      final ids = cosmeticCatalog.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final c in cosmeticCatalog) {
        expect(c.id, startsWith('${CosmeticDefinition.idPrefix(c.category)}.'));
      }
    });

    test('every category default exists, is free and available, in its own category', () {
      for (final e in defaultCosmeticIds.entries) {
        final def = cosmeticById(e.value)!;
        expect(def.category, e.key);
        expect(def.unlock, isA<Free>());
        expect(def.availability, Availability.available);
      }
    });

    test('characters support all six states', () {
      for (final c in cosmeticsIn(CosmeticCategory.character)) {
        expect(c.supportedStates, CharacterState.values.toSet());
      }
    });

    test('board themes keep X and O distinct and readable (>=3:1) on every in-game board layer', () {
      final activeBoard = Color.alphaBlend(AppTheme.amberDim, AppTheme.bg);
      for (final t in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>()) {
        expect(t.x, isNot(t.o), reason: t.id);
        for (final mark in [t.x, t.o]) {
          // Plain board, active (amber) board, and the 15% last-move highlight on top of each (see CellWidget).
          for (final base in [AppTheme.bg, activeBoard]) {
            for (final bg in [base, Color.alphaBlend(mark.withValues(alpha: 0.15), base)]) {
              expect(_contrast(mark, bg), greaterThanOrEqualTo(3), reason: '${t.id} $mark on $bg');
            }
          }
        }
        expect(_contrast(t.x, t.o), greaterThan(1.3), reason: '${t.id} X vs O');
      }
    });
  });

  test('LocalEntitlements owns free items only', () {
    const e = LocalEntitlements();
    expect(e.owns('symbol.chunky'), isTrue);
    expect(e.owns('victory.mascot_dance'), isTrue); // free, though not yet available
    expect(e.owns('nope.nope'), isFalse);
  });

  group('loadout', () {
    test('fresh install equips every default', () async {
      final c = await _container({});
      expect(c.read(loadoutProvider), defaultCosmeticIds);
    });

    test('equip accepts valid ids, rejects unknown / unavailable / wrong-category', () async {
      final c = await _container({});
      final n = c.read(loadoutProvider.notifier);
      expect(n.equip('symbol.chunky'), isTrue);
      expect(n.equip('nope.x'), isFalse);
      expect(n.equip('victory.mascot_dance'), isFalse);
      expect(n.equip('place.stamp', category: CosmeticCategory.symbolStyle), isFalse);
      expect(c.read(loadoutProvider)[CosmeticCategory.symbolStyle], 'symbol.chunky');
      expect(c.read(loadoutProvider)[CosmeticCategory.placementAnimation], 'place.pop');
    });

    test('rejects unowned ids', () async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
          entitlementsProvider.overrideWithValue(_NothingOwned()),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(loadoutProvider.notifier).equip('symbol.chunky'), isFalse);
      expect(c.read(loadoutProvider)[CosmeticCategory.symbolStyle], 'symbol.neon');
    });

    test('persists across a restart; unknown or wrong-category stored ids fall back to defaults', () async {
      final c = await _container({});
      c.read(loadoutProvider.notifier)
        ..equip('board.forest')
        ..equip('place.stamp');
      final prefs = c.read(sharedPreferencesProvider);
      final c2 = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c2.dispose);
      expect(c2.read(equippedBoardThemeProvider).id, 'board.forest');
      expect(c2.read(equippedPlacementProvider), 'place.stamp');

      final bad = await _container({
        'loadout.symbolStyle': 'symbol.gone',
        'loadout.boardTheme': 'place.pop',
        'loadout.placementAnimation': 'place.stamp',
      });
      final l = bad.read(loadoutProvider);
      expect(l[CosmeticCategory.symbolStyle], 'symbol.neon');
      expect(l[CosmeticCategory.boardTheme], 'board.default_dark');
      expect(l[CosmeticCategory.placementAnimation], 'place.stamp');
    });

    test('legacy settings.boardTheme migrates once; an existing loadout wins', () async {
      final c = await _container({'settings.boardTheme': 'neonArcade'});
      expect(c.read(equippedBoardThemeProvider).id, 'board.neon_arcade');
      final marks = c.read(markColorsProvider);
      expect(marks.x, const Color(0xFF00FFFF));

      final both = await _container({'settings.boardTheme': 'neonArcade', 'loadout.boardTheme': 'board.forest'});
      expect(both.read(equippedBoardThemeProvider).id, 'board.forest');

      final junk = await _container({'settings.boardTheme': 'removedTheme'});
      expect(junk.read(equippedBoardThemeProvider).id, 'board.default_dark');
    });

    test('migrated theme survives equipping another category and a restart', () async {
      final c = await _container({'settings.boardTheme': 'neonArcade'});
      expect(c.read(equippedBoardThemeProvider).id, 'board.neon_arcade');
      c.read(loadoutProvider.notifier).equip('place.stamp');
      await Future<void>.delayed(Duration.zero);
      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getString('loadout.boardTheme'), 'board.neon_arcade');
      expect(prefs.get('settings.boardTheme'), isNull);
      final c2 = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(c2.dispose);
      expect(c2.read(equippedBoardThemeProvider).id, 'board.neon_arcade');
    });
  });

  group('rendering', () {
    Widget host(ProviderContainer c, Widget child) => UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: Center(child: child)),
      ),
    );

    testWidgets('SymbolView draws every style for both players', (tester) async {
      final c = await _container({});
      for (final style in cosmeticsIn(CosmeticCategory.symbolStyle)) {
        for (final p in Player.values) {
          await tester.pumpWidget(host(c, SymbolView(player: p, styleId: style.id, size: 60)));
          expect(find.byType(SymbolView), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '${style.id} $p');
        }
      }
    });

    testWidgets('cell placement uses the equipped animation (stamp starts big, pop starts small)', (tester) async {
      Future<List<double>> scales(String placeId) async {
        final c = await _container({'loadout.placementAnimation': placeId});
        Widget cell(Player? owner, {bool last = false}) => host(
          c,
          SizedBox(
            width: 60,
            height: 60,
            child: CellWidget(
              cellState: CellState(owner: owner),
              boardIndex: 0,
              cellIndex: 0,
              cellSize: 60,
              isLast: last,
            ),
          ),
        );
        await tester.pumpWidget(cell(null));
        await tester.pumpWidget(cell(Player.playerOne, last: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        return tester
            .widgetList<Transform>(find.descendant(of: find.byType(CellWidget), matching: find.byType(Transform)))
            .map((t) => t.transform.storage[0])
            .toList();
      }

      expect((await scales(CosmeticIds.placeStamp)).any((v) => v > 1.1), isTrue);
      final pop = await scales('place.pop');
      expect(pop.any((v) => v < 0.9), isTrue);
      expect(pop.any((v) => v > 1.1), isFalse);
    });

    testWidgets('changing the placement cosmetic does not replay an already-placed mark', (tester) async {
      final c = await _container({});
      Widget cell(Player? owner) => host(
        c,
        SizedBox(
          width: 60,
          height: 60,
          child: CellWidget(
            cellState: CellState(owner: owner),
            boardIndex: 0,
            cellIndex: 0,
            cellSize: 60,
            isLast: owner != null,
          ),
        ),
      );
      List<double> scales() => tester
          .widgetList<Transform>(find.descendant(of: find.byType(CellWidget), matching: find.byType(Transform)))
          .map((t) => t.transform.storage[0])
          .toList();
      await tester.pumpWidget(cell(null));
      await tester.pumpWidget(cell(Player.playerOne));
      await tester.pumpAndSettle();
      c.read(loadoutProvider.notifier).equip(CosmeticIds.placeStamp);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(scales().every((v) => (v - 1).abs() < 0.01), isTrue, reason: '${scales()}');
    });
  });
}

class _NothingOwned implements EntitlementService {
  @override
  bool owns(String id) => false;
}
