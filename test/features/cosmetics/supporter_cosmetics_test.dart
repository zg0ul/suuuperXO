import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/placement_effect.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/victory_celebration.dart';
import 'package:suuuperxo/features/store/domain/store_ids.dart';
import 'package:suuuperxo/l10n/l10n.dart';

/// The Supporter Pack's six legendary items and the eight earned or bought with coins that shipped beside it.
const _pack = [
  CosmeticIds.characterCrown,
  CosmeticIds.boardAurora,
  CosmeticIds.boardSynthwave,
  CosmeticIds.symbolGilded,
  CosmeticIds.placeSparkle,
  CosmeticIds.victoryFireworks,
];

Widget _host(Widget child, {bool reduceMotion = false}) => ProviderScope(
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Localizations(
      locale: const Locale('en'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  ),
);

void main() {
  group('catalog', () {
    test('the pack is six legendary items, all locked behind the one purchase', () {
      for (final id in _pack) {
        final item = cosmeticById(id)!;
        expect(item.rarity, Rarity.legendary, reason: id);
        expect(item.unlock, isA<Purchase>(), reason: id);
        expect((item.unlock as Purchase).entitlement, StoreIds.supporterPack, reason: id);
        expect(const LocalEntitlements().owns(id), isFalse, reason: 'not owned until a purchase lands');
      }
      expect(
        cosmeticCatalog.where((c) => c.unlock is Purchase).map((c) => c.id),
        unorderedEquals(_pack),
        reason: 'nothing else is sold',
      );
    });

    test('earned items unlock where docs/progression.md says', () {
      expect(cosmeticById(CosmeticIds.characterZig)!.unlock, isA<Level>().having((l) => l.level, 'level', 5));
      expect(cosmeticById(CosmeticIds.boardSunset)!.unlock, isA<Level>().having((l) => l.level, 'level', 4));
      expect(cosmeticById(CosmeticIds.symbolBrush)!.unlock, isA<Level>().having((l) => l.level, 'level', 7));
      expect(cosmeticById(CosmeticIds.boardCandyPop)!.unlock, isA<MatchesCompleted>().having((m) => m.count, 'n', 30));
      expect(const LocalEntitlements(level: 5).owns(CosmeticIds.characterZig), isTrue);
      expect(const LocalEntitlements(level: 4).owns(CosmeticIds.characterZig), isFalse);
      expect(const LocalEntitlements(matches: 30).owns(CosmeticIds.boardCandyPop), isTrue);
    });

    test('every mascot id fits what the server accepts, so a new mascot needs no deploy', () {
      final shape = RegExp(r'^character\.[a-z0-9_]{1,32}$'); // functions/src/rooms.ts parseCharacter
      for (final c in cosmeticsIn(CosmeticCategory.character)) {
        expect(c.id, matches(shape));
      }
    });

    test('a light theme has its own colours for the dark chrome, like Arctic White', () {
      final candy = boardThemeById(CosmeticIds.boardCandyPop);
      expect(candy.screenIsLight, isTrue);
      expect(candy.chromeYou, isNotNull);
      expect(candy.chromeThem, isNotNull);
    });
  });

  group('online compatibility', () {
    // An older app does not know the newer ids: they must resolve to "unknown", never throw.
    test('lookups of an id this build does not know degrade quietly', () {
      expect(characterById('character.from_the_future'), isNull);
      expect(boardThemeById('board.from_the_future').id, 'board.default_dark');
    });

    testWidgets('a mascot id this build has no drawing for renders as the fallback mascot', (tester) async {
      for (final state in CharacterState.values) {
        await tester.pumpWidget(_host(CharacterView(characterId: 'character.from_the_future', state: state, size: 96)));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '$state');
      }
    });
  });

  group('equipping', () {
    test('a Purchase-locked item cannot be equipped, and a stored choice falls back to the default', () async {
      SharedPreferences.setMockInitialValues({
        'loadout.character': CosmeticIds.characterCrown,
        'loadout.victoryCelebration': CosmeticIds.victoryFireworks,
      });
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance())],
      );
      addTearDown(c.dispose);
      expect(c.read(loadoutProvider)[CosmeticCategory.character], CosmeticIds.characterExo);
      expect(c.read(equippedVictoryProvider), 'victory.confetti');
      expect(c.read(loadoutProvider.notifier).equip(CosmeticIds.victoryFireworks), isFalse);
    });

    test('once owned, Fireworks is equipped and kept across a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ProviderContainer make() => ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          entitlementsProvider.overrideWithValue(_Owns()),
        ],
      );
      final first = make();
      addTearDown(first.dispose);
      expect(first.read(loadoutProvider.notifier).equip(CosmeticIds.victoryFireworks), isTrue);
      final second = make();
      addTearDown(second.dispose);
      expect(second.read(equippedVictoryProvider), CosmeticIds.victoryFireworks);
    });
  });

  group('motion', () {
    testWidgets('Fireworks loops, and holds one frame under reduced motion', (tester) async {
      await tester.pumpWidget(
        _host(const VictoryCelebration(celebrationId: CosmeticIds.victoryFireworks), reduceMotion: true),
      );
      await tester.pumpAndSettle(); // nothing is animating
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(_host(const VictoryCelebration(celebrationId: CosmeticIds.victoryFireworks)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Confetti stays still, and an unknown celebration falls back to it', (tester) async {
      for (final id in ['victory.confetti', 'victory.from_the_future']) {
        await tester.pumpWidget(_host(VictoryCelebration(celebrationId: id)));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.hasRunningAnimations, isFalse, reason: id);
      }
    });

    testWidgets('Splash and Sparkle play once and finish; reduced motion shows the mark alone', (tester) async {
      const mark = SizedBox(key: ValueKey('mark'), width: 20, height: 20);
      for (final id in [CosmeticIds.placeSplash, CosmeticIds.placeSparkle]) {
        await tester.pumpWidget(
          _host(PlacementEffect(placementId: id, size: 60, color: const Color(0xFF45F0CB), child: mark)),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.hasRunningAnimations, isTrue, reason: id);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.hasRunningAnimations, isFalse, reason: '$id ends');
        expect(tester.takeException(), isNull, reason: id);

        await tester.pumpWidget(
          _host(
            PlacementEffect(placementId: id, size: 60, color: const Color(0xFF45F0CB), child: mark),
            reduceMotion: true,
          ),
        );
        expect(
          find
              .byType(CustomPaint)
              .evaluate()
              .where((e) => e.widget is CustomPaint && (e.widget as CustomPaint).painter != null),
          isEmpty,
          reason: id,
        );
      }
    });
  });
}

class _Owns implements EntitlementService {
  @override
  bool owns(String id) => true;
}
