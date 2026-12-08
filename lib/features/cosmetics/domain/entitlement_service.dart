import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/unlock_progress.dart';

abstract interface class EntitlementService {
  bool owns(String id);
}

/// Offline ownership: an item is owned once its unlock condition is met ([matches] = games Stats counts).
/// ponytail: swap for a server-backed service when purchases exist.
class LocalEntitlements implements EntitlementService {
  final int matches;

  const LocalEntitlements({this.matches = 0});

  @override
  bool owns(String id) {
    final def = cosmeticById(id);
    return def != null && (UnlockProgress.of(def.unlock, matches: matches)?.satisfied ?? false);
  }
}
