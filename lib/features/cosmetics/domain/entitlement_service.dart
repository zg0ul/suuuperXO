import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/cosmetics/domain/unlock_progress.dart';

abstract interface class EntitlementService {
  bool owns(String id);
}

/// Offline ownership: an item is owned once its unlock condition is met ([matches] = games Stats counts, [level] and
/// [achievements] from progression), or once it is in [purchased] (bought with coins, or kept from before it was
/// gated). A [Purchase] item is owned while its entitlement is in [storeEntitlements]. ponytail: swap for a server-backed service when coins can be bought, gifted or traded.
class LocalEntitlements implements EntitlementService {
  final int matches;
  final int level;
  final Set<String> achievements;
  final Set<String> purchased;

  /// Entitlements held in the store (`StoreIds`), for items sold for money.
  final Set<String> storeEntitlements;

  const LocalEntitlements({
    this.matches = 0,
    this.level = 1,
    this.achievements = const {},
    this.purchased = const {},
    this.storeEntitlements = const {},
  });

  @override
  bool owns(String id) {
    final def = cosmeticById(id);
    return def != null && ownsDefinition(def);
  }

  bool ownsDefinition(CosmeticDefinition def) {
    // First, and the only way to own these: [purchased] is saved on the phone and could be edited to list them.
    if (def.unlock case Purchase(:final entitlement)) return storeEntitlements.contains(entitlement);
    if (purchased.contains(def.id)) return true;
    // Coins only measure what the player can afford; a coin item is owned once bought.
    if (def.unlock is Coins) return false;
    final context = UnlockContext(matches: matches, level: level, achievements: achievements);
    return UnlockProgress.of(def.unlock, matches: matches, context: context)?.satisfied ?? false;
  }
}
