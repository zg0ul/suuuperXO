import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/cosmetics/domain/character_state.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/character_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/l10n/l10n.dart';

const MarkColors _marks = (x: Color(0xFF112233), o: Color(0xFFAABBCC));

const _ids = ['character.exo', 'character.ola', 'character.bloo', 'character.zig', 'character.puff', 'character.crown'];

Widget _host(Widget child, {bool disableAnimations = false}) => ProviderScope(
  overrides: [accentColorsProvider.overrideWithValue(_marks)],
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Localizations(
      locale: const Locale('en'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('every state builds for every character at 48 and 160 without exceptions', (tester) async {
    for (final id in _ids) {
      for (final state in CharacterState.values) {
        for (final size in [48.0, 160.0]) {
          await tester.pumpWidget(_host(CharacterView(characterId: id, state: state, size: size)));
          await tester.pump(const Duration(milliseconds: 700));
          expect(tester.takeException(), isNull, reason: '$id $state $size');
          expect(tester.getSize(find.byType(CharacterView)), Size.square(size));
        }
      }
    }
  });

  testWidgets('badge follows the side being played; Bloo has no badge without a side', (tester) async {
    Future<List<int>> pixels(CharacterView view) async {
      final key = GlobalKey();
      await tester.pumpWidget(_host(RepaintBoundary(key: key, child: view), disableAnimations: true));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
      });
      return bytes!.toList();
    }

    final none = await pixels(const CharacterView(characterId: 'character.bloo', animate: false));
    final asO = await pixels(
      const CharacterView(characterId: 'character.bloo', side: Player.playerTwo, animate: false),
    );
    final asX = await pixels(
      const CharacterView(characterId: 'character.bloo', side: Player.playerOne, animate: false),
    );
    expect(asO, isNot(none));
    expect(asX, isNot(asO));
  });

  testWidgets("the body wears the colour of its player's marks, or its own outside a match", (tester) async {
    Future<Color> body(CharacterView view) async {
      final key = GlobalKey();
      await tester.pumpWidget(_host(RepaintBoundary(key: key, child: view), disableAnimations: true));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        return image.toByteData(format: ui.ImageByteFormat.rawRgba);
      }))!;
      // The forehead: inside every silhouette and above the eyes.
      const at = (26 * 96 + 48) * 4;
      return Color.fromARGB(255, bytes.getUint8(at), bytes.getUint8(at + 1), bytes.getUint8(at + 2));
    }

    for (final id in _ids) {
      expect(
        await body(CharacterView(characterId: id, side: Player.playerOne, animate: false)),
        _marks.x,
        reason: id,
      );
      expect(
        await body(CharacterView(characterId: id, side: Player.playerTwo, animate: false)),
        _marks.o,
        reason: id,
      );
      expect(await body(CharacterView(characterId: id, animate: false)), characterById(id)!.color, reason: id);
    }
  });

  testWidgets('unknown id falls back to Exo', (tester) async {
    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.nope')));
    expect(find.bySemanticsLabel('Exo, idle'), findsOneWidget);
  });

  testWidgets('semantics label is localized and overridable', (tester) async {
    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.ola', state: CharacterState.happy)));
    expect(find.bySemanticsLabel('Ola, happy'), findsOneWidget);
    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.ola', semanticLabel: 'You')));
    expect(find.bySemanticsLabel('You'), findsOneWidget);
  });

  testWidgets('reduced motion and animate:false leave no scheduled frames', (tester) async {
    await tester.pumpWidget(
      _host(const CharacterView(characterId: 'character.exo', state: CharacterState.victory), disableAnimations: true),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(
      _host(const CharacterView(characterId: 'character.ola', state: CharacterState.thinking, animate: false)),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('animated view schedules frames, and stops when animate flips off', (tester) async {
    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.exo')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.exo', animate: false)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('changing state and body color mid-animation pumps without error', (tester) async {
    await tester.pumpWidget(_host(const CharacterView(characterId: 'character.exo')));
    await tester.pump(const Duration(milliseconds: 500));
    for (final state in CharacterState.values) {
      await tester.pumpWidget(
        _host(CharacterView(characterId: 'character.exo', state: state, bodyColor: const Color(0xFF123456))),
      );
      await tester.pump(const Duration(milliseconds: 90));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('contact sheet', skip: Platform.environment['CHAR_SHEET'] != '1', (tester) async {
    const cell = 160.0;
    const gap = 16.0;
    final key = GlobalKey();
    tester.view.physicalSize = Size(
      2 * gap + CharacterState.values.length * (cell + gap),
      2 * gap + _ids.length * (cell + gap),
    );
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: const Color(0xFF1A1D3A),
            child: Padding(
              padding: const EdgeInsets.all(gap),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final id in _ids)
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final state in CharacterState.values)
                            Padding(
                              padding: const EdgeInsets.only(right: gap),
                              child: CharacterView(characterId: id, state: state, size: cell, animate: false),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/character_sheet.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
