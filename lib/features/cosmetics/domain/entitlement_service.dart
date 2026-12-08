import 'package:suuuperxo/features/cosmetics/domain/cosmetic_catalog.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';

abstract interface class EntitlementService {
  bool owns(String id);
}

/// Offline ownership: everything free. ponytail: swap for a server-backed service when purchases exist.
class LocalEntitlements implements EntitlementService {
  const LocalEntitlements();

  @override
  bool owns(String id) => cosmeticById(id)?.unlock is Free;
}
