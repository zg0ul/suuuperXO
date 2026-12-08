import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';

final entitlementsProvider = Provider<EntitlementService>((ref) => const LocalEntitlements());

/// Equipped cosmetic id per category.
typedef Loadout = Map<CosmeticCategory, String>;

typedef MarkColors = ({Color x, Color o});

class LoadoutNotifier extends Notifier<Loadout> {
  static const _prefix = 'loadout.';
  // Written by the pre-cosmetics settings; read once to migrate.
  static const _legacyThemeKey = 'settings.boardTheme';

  late final _prefs = ref.read(sharedPreferencesProvider);

  bool _equippable(CosmeticDefinition? def, {CosmeticCategory? category}) =>
      def != null &&
      (category == null || def.category == category) &&
      def.availability == Availability.available &&
      ref.read(entitlementsProvider).owns(def.id);

  @override
  Loadout build() {
    // Same tolerance as AppSettingsNotifier: unreadable storage means defaults, never a crash.
    Object? read(String key) {
      try {
        return _prefs.get(key);
      } catch (_) {
        return null;
      }
    }

    final hasStored = defaultCosmeticIds.keys.any((c) => read('$_prefix${c.name}') != null);
    final legacy = hasStored ? null : _legacyThemeId(read(_legacyThemeKey));
    final loadout = <CosmeticCategory, String>{};
    for (final entry in defaultCosmeticIds.entries) {
      final stored = read('$_prefix${entry.key.name}');
      final candidate = stored is String ? stored : (entry.key == CosmeticCategory.boardTheme ? legacy : null);
      loadout[entry.key] = candidate != null && _equippable(cosmeticById(candidate), category: entry.key)
          ? candidate
          : entry.value;
    }
    return loadout;
  }

  /// `forest` -> `board.forest`, `neonArcade` -> `board.neon_arcade`.
  static String? _legacyThemeId(Object? raw) =>
      raw is String ? 'board.${raw.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}')}' : null;

  /// Returns false (and changes nothing) for unknown, unowned, unavailable or wrong-category ids.
  bool equip(String id, {CosmeticCategory? category}) {
    final def = cosmeticById(id);
    if (!_equippable(def, category: category)) return false;
    state = {...state, def!.category: id};
    unawaited(_prefs.setString('$_prefix${def.category.name}', id));
    if (def.category == CosmeticCategory.boardTheme) ref.read(appAnalyticsProvider).themeApplied(id);
    return true;
  }
}

final loadoutProvider = NotifierProvider<LoadoutNotifier, Loadout>(LoadoutNotifier.new);

final equippedBoardThemeProvider = Provider<BoardThemeDefinition>(
  (ref) => boardThemeById(ref.watch(loadoutProvider)[CosmeticCategory.boardTheme]),
);

/// X/O colours for every mark and accent; comes from the equipped board theme.
final markColorsProvider = Provider<MarkColors>((ref) {
  final t = ref.watch(equippedBoardThemeProvider);
  return (x: t.x, o: t.o);
});

final equippedSymbolStyleProvider = Provider<String>(
  (ref) => ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.symbolStyle]!)),
);

final equippedPlacementProvider = Provider<String>(
  (ref) => ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.placementAnimation]!)),
);
