import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/application/match_colors.dart';
import 'package:suuuperxo/features/cosmetics/application/opponent_character.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/entitlement_service.dart';
import 'package:suuuperxo/features/cosmetics/domain/unlock_progress.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/features/store/application/store_providers.dart';

/// Reactive: owning an item can change when a match finishes, a level or achievement is reached, an item is bought
/// or a store purchase lands, so the loadout re-resolves and equipping works at once.
final entitlementsProvider = Provider<EntitlementService>((ref) {
  final progress = ref.watch(progressionProvider);
  return LocalEntitlements(
    matches: ref.watch(matchesCompletedProvider),
    level: progress.level.level,
    achievements: progress.achievements.keys.toSet(),
    purchased: {...progress.purchased, ...ref.watch(grandfatheredCosmeticsProvider)},
    storeEntitlements: ref.watch(storeEntitlementsProvider),
  );
});

/// Progress toward unlocking [id]; null when the item is unknown or its condition has no measurable progress.
final unlockProgressProvider = Provider.family<UnlockProgress?, String>((ref, id) {
  final def = cosmeticById(id);
  if (def == null) return null;
  final progress = ref.watch(progressionProvider);
  final matches = ref.watch(matchesCompletedProvider);
  return UnlockProgress.of(
    def.unlock,
    matches: matches,
    context: UnlockContext(
      matches: matches,
      level: progress.level.level,
      achievements: progress.achievements.keys.toSet(),
      coins: progress.coins,
    ),
  );
});

/// Items that were free when the player equipped them and are now earned by level, achievement or coins. Taken once,
/// on the first launch that knows progression, from the stored loadout, and kept: nobody loses what they were using.
final grandfatheredCosmeticsProvider = Provider<Set<String>>((ref) {
  const key = 'cosmetics.grandfathered_v1';
  try {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.get(key);
    if (stored is List) return {...stored.whereType<String>()};
    final equipped = {
      for (final category in CosmeticCategory.values) prefs.get('${LoadoutNotifier._prefix}${category.name}'),
      LoadoutNotifier._legacyThemeId(prefs.get(LoadoutNotifier._legacyThemeKey)),
    };
    final kept = {
      for (final id in equipped.whereType<String>())
        if (cosmeticById(id)?.unlock case Level() || Achievement() || Coins()) id,
    };
    unawaited(prefs.setStringList(key, kept.toList()));
    return kept;
  } on Object {
    return const {};
  }
});

/// Equipped cosmetic id per category.
typedef Loadout = Map<CosmeticCategory, String>;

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
    // Rebuild when ownership changes (history loads, a match finishes): a stored item that was unowned a moment ago
    // is restored, and persisted choices are re-read from prefs.
    ref.watch(entitlementsProvider);
    // Same tolerance as AppSettingsNotifier: unreadable storage means defaults, never a crash.
    Object? read(String key) {
      try {
        return _prefs.get(key);
      } catch (_) {
        return null;
      }
    }

    // One-time migration: a pre-cosmetics theme choice fills the board slot only if that slot was never stored,
    // and is persisted at once so it survives later equips of other categories.
    final boardKey = '$_prefix${CosmeticCategory.boardTheme.name}';
    if (read(boardKey) == null) {
      final legacy = _legacyThemeId(read(_legacyThemeKey));
      if (legacy != null && _equippable(cosmeticById(legacy), category: CosmeticCategory.boardTheme)) {
        unawaited(_prefs.setString(boardKey, legacy).then((_) => _prefs.remove(_legacyThemeKey)));
        return _resolve(read, override: legacy);
      }
    }
    return _resolve(read);
  }

  Loadout _resolve(Object? Function(String) read, {String? override}) {
    final loadout = <CosmeticCategory, String>{};
    for (final entry in defaultCosmeticIds.entries) {
      final stored = entry.key == CosmeticCategory.boardTheme && override != null
          ? override
          : read('$_prefix${entry.key.name}');
      loadout[entry.key] = stored is String && _equippable(cosmeticById(stored), category: entry.key)
          ? stored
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
    ref.read(appAnalyticsProvider).cosmeticEquipped(category: def.category.name, item: id);
    return true;
  }
}

final loadoutProvider = NotifierProvider<LoadoutNotifier, Loadout>(LoadoutNotifier.new);

final equippedBoardThemeProvider = Provider<BoardThemeDefinition>(
  (ref) => boardThemeById(ref.watch(loadoutProvider)[CosmeticCategory.boardTheme]),
);

/// X/O colours for marks ON the board (cells, won boards, win lines).
///
/// These defaults fit every screen where this player has X and meets the stand-in opponent: local and bot matches,
/// the tutorial, the Locker. An online room shadows them through `MatchColorsScope`.
final markColorsProvider = Provider<MarkColors>((ref) => ref.watch(_localColorsProvider).marks);

/// The same two colours for mascots and player names, on the dark app surfaces around the board.
final accentColorsProvider = Provider<MarkColors>((ref) => ref.watch(_localColorsProvider).accents);

final _localColorsProvider = Provider<MatchColors>((ref) {
  final mine = ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.character]!));
  return matchColors(ref.watch(equippedBoardThemeProvider), mine: mine, theirs: opponentCharacterFor(mine));
});

final equippedSymbolStyleProvider = Provider<String>(
  (ref) => ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.symbolStyle]!)),
);

final equippedPlacementProvider = Provider<String>(
  (ref) => ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.placementAnimation]!)),
);

final equippedVictoryProvider = Provider<String>(
  (ref) => ref.watch(loadoutProvider.select((l) => l[CosmeticCategory.victoryCelebration]!)),
);
