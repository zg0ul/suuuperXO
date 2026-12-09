import 'package:flutter/rendering.dart';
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
import 'package:suuuperxo/features/cosmetics/domain/unlock_progress.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/presentation/widgets/cell.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';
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

    // Rule: a mark reaches 3:1 on every layer it can sit on. The legal-move signal is the active border, which must
    // reach 3:1 against the board on its own (WCAG 1.4.11); the active tint is redundant reinforcement and must
    // still be visible (>=1.15:1) but cannot be strong, because a stronger tint would push marks under 3:1.
    test('every board theme keeps marks, active border and legal tint readable on every layer', () {
      for (final t in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>()) {
        final bg = t.preview;
        final active = Color.alphaBlend(t.activeFill, bg);
        expect(t.x, isNot(t.o), reason: t.id);
        expect(_contrast(t.x, t.o), greaterThan(1.3), reason: '${t.id} X vs O');
        expect(_contrast(Color.alphaBlend(t.activeBorder, bg), bg), greaterThanOrEqualTo(3), reason: '${t.id} border');
        expect(_contrast(active, bg), greaterThanOrEqualTo(1.15), reason: '${t.id} active tint');
        for (final mark in [t.x, t.o]) {
          // Board, active board, 15% last-move highlight on each (CellWidget), and the solid won-board tile.
          final layers = {
            'board': bg,
            'active': active,
            'last on board': Color.alphaBlend(mark.withValues(alpha: 0.15), bg),
            'last on active': Color.alphaBlend(mark.withValues(alpha: 0.15), active),
            'won fill': wonTileFill(bg, mark),
          };
          layers.forEach((name, layer) {
            expect(_contrast(mark, layer), greaterThanOrEqualTo(3), reason: '${t.id} $mark on $name');
          });
        }
      }
    });
  });

  test('every board theme keeps chrome accents readable (>=3:1) on every dark app surface', () {
    for (final t in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>()) {
      for (final surface in [AppTheme.bg, AppTheme.canvas, AppTheme.card, AppTheme.cardRaised]) {
        expect(_contrast(t.accentX, surface), greaterThanOrEqualTo(3), reason: '${t.id} accent X on $surface');
        expect(_contrast(t.accentO, surface), greaterThanOrEqualTo(3), reason: '${t.id} accent O on $surface');
      }
      expect(_contrast(t.accentX, t.accentO), greaterThan(1.3), reason: '${t.id} accent X vs O');
    }
  });

  test('LocalEntitlements owns free items, and match-gated ones once their count is met', () {
    const e = LocalEntitlements();
    expect(e.owns('symbol.chunky'), isTrue);
    expect(e.owns('victory.mascot_dance'), isTrue); // free, though not yet available
    expect(e.owns('nope.nope'), isFalse);
    expect(e.owns('character.bloo'), isFalse);
    expect(const LocalEntitlements(matches: 9).owns('character.bloo'), isFalse);
    expect(const LocalEntitlements(matches: 10).owns('character.bloo'), isTrue);
    expect(const LocalEntitlements(matches: 10).owns('symbol.pixel'), isFalse);
    expect(const LocalEntitlements(matches: 20).owns('symbol.pixel'), isTrue);
  });

  group('unlock progress', () {
    final history = <MatchSummary>[];
    MatchSummary match(int i) => MatchSummary(
      matchId: 'm$i',
      completedAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
      mode: GameMode.classic,
      bot: null,
      outcome: MatchOutcome.win,
      moveCount: 20,
    );

    Future<ProviderContainer> withHistory() async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
          matchHistoryProvider.overrideWith((ref) async => List.of(history)),
        ],
      );
      addTearDown(c.dispose);
      c.listen(matchHistoryProvider, (_, _) {}); // autoDispose provider: keep it alive
      await c.read(matchHistoryProvider.future);
      return c;
    }

    test('value maths', () {
      const p = UnlockProgress(current: 4, target: 10);
      expect((p.fraction, p.satisfied), (0.4, false));
      const done = UnlockProgress(current: 12, target: 10);
      expect((done.fraction, done.satisfied), (1.0, true));
      expect(UnlockProgress.of(const Level(3), matches: 99), isNull);
      expect(UnlockProgress.of(const Purchase('x'), matches: 99), isNull);
      expect(UnlockProgress.of(const Free(), matches: 0)!.satisfied, isTrue);
    });

    test('progress and ownership follow match history, and equipping works right after the 10th match', () async {
      history
        ..clear()
        ..addAll([for (var i = 0; i < 9; i++) match(i)]);
      final c = await withHistory();
      var p = c.read(unlockProgressProvider('character.bloo'))!;
      expect((p.current, p.target, p.satisfied), (9, 10, false));
      expect(c.read(unlockProgressProvider('symbol.pixel'))!.fraction, closeTo(0.45, 1e-9));
      expect(c.read(unlockProgressProvider('victory.confetti'))!.satisfied, isTrue);
      expect(c.read(unlockProgressProvider('nope.nope')), isNull);
      expect(c.read(loadoutProvider.notifier).equip('character.bloo'), isFalse);

      history.add(match(9));
      c.invalidate(matchHistoryProvider);
      await c.read(matchHistoryProvider.future);
      p = c.read(unlockProgressProvider('character.bloo'))!;
      expect((p.current, p.satisfied), (10, true));
      expect(c.read(loadoutProvider.notifier).equip('character.bloo'), isTrue);
      expect(c.read(loadoutProvider)[CosmeticCategory.character], 'character.bloo');
      expect(c.read(loadoutProvider.notifier).equip('symbol.pixel'), isFalse);
    });

    test('a stored locked-then-owned choice is restored once history loads', () async {
      history
        ..clear()
        ..addAll([for (var i = 0; i < 10; i++) match(i)]);
      SharedPreferences.setMockInitialValues({'loadout.character': 'character.bloo'});
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
          matchHistoryProvider.overrideWith((ref) async => List.of(history)),
        ],
      );
      addTearDown(c.dispose);
      c.listen(matchHistoryProvider, (_, _) {});
      c.listen(loadoutProvider, (_, _) {});
      expect(c.read(loadoutProvider)[CosmeticCategory.character], 'character.exo'); // history not loaded yet
      await c.read(matchHistoryProvider.future);
      expect(c.read(loadoutProvider)[CosmeticCategory.character], 'character.bloo');
    });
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

    testWidgets('locked items stay previewable: renderers take any id regardless of ownership', (tester) async {
      final c = await _container({});
      expect(const LocalEntitlements().owns('character.bloo'), isFalse);
      expect(const LocalEntitlements().owns('symbol.pixel'), isFalse);
      await tester.pumpWidget(
        host(
          c,
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CharacterView(characterId: 'character.bloo', state: CharacterState.victory, size: 80),
              SymbolView(player: Player.playerOne, styleId: 'symbol.pixel', size: 60),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Bloo, celebrating'), findsOneWidget);
      expect(c.read(loadoutProvider)[CosmeticCategory.symbolStyle], 'symbol.neon'); // rendering did not equip
    });

    // Every style paints with the theme's mark colour only (chunky's sticker outline is the board colour), so the
    // per-theme contrast rule covers theme x style.
    testWidgets('every symbol style draws only the theme mark colour (and the board colour as outline)', (
      tester,
    ) async {
      for (final theme in cosmeticsIn(CosmeticCategory.boardTheme).cast<BoardThemeDefinition>()) {
        final c = await _container({'loadout.boardTheme': theme.id});
        for (final style in cosmeticsIn(CosmeticCategory.symbolStyle)) {
          for (final p in Player.values) {
            final key = GlobalKey();
            await tester.pumpWidget(
              host(
                c,
                RepaintBoundary(
                  key: key,
                  child: SymbolView(player: p, styleId: style.id, size: 60),
                ),
              ),
            );
            final mark = p == Player.playerOne ? theme.x : theme.o;
            final seen = <int>{};
            await tester.runAsync(() async {
              final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final data = (await image.toByteData())!;
              for (var i = 0; i < data.lengthInBytes; i += 4) {
                if (data.getUint8(i + 3) == 255) {
                  seen.add(data.getUint8(i) << 16 | data.getUint8(i + 1) << 8 | data.getUint8(i + 2));
                }
              }
            });
            // Anti-aliased edges blend mark and board colour, so each channel must lie between the two.
            final m = mark.toARGB32() & 0xFFFFFF;
            final o = theme.preview.toARGB32() & 0xFFFFFF;
            bool between(int c) => [16, 8, 0].every((sh) {
              final v = c >> sh & 255, lo = m >> sh & 255, hi = o >> sh & 255;
              return v >= (lo < hi ? lo : hi) && v <= (lo < hi ? hi : lo);
            });
            expect(seen.where((c) => !between(c)), isEmpty, reason: '${theme.id} ${style.id} $p');
            expect(seen, contains(m), reason: '${theme.id} ${style.id} $p');
          }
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
