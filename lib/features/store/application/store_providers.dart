import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/store/data/revenuecat_store.dart';
import 'package:suuuperxo/features/store/data/store_config.dart';
import 'package:suuuperxo/features/store/data/unavailable_store.dart';
import 'package:suuuperxo/features/store/domain/store_product.dart';
import 'package:suuuperxo/features/store/domain/store_repository.dart';

final storeConfigProvider = Provider<StoreConfig?>((ref) => StoreConfig.forFlavor(appFlavor, defaultTargetPlatform));

/// RevenueCat when the build has a key, otherwise a store that sells nothing. An empty key is logged and never
/// replaced by another flavor's key.
final storeRepositoryProvider = Provider<StoreRepository>((ref) {
  final config = ref.watch(storeConfigProvider);
  if (config == null) return const UnavailableStore();
  if (!config.hasKey) {
    debugPrint('Store: no RevenueCat key for flavor "$appFlavor"; purchases are hidden.');
    return const UnavailableStore();
  }
  return RevenueCatStore(config);
});

/// Whether this build sells anything. False hides the Locker cards and Settings' restore row.
final storeAvailableProvider = Provider<bool>((ref) => ref.watch(storeRepositoryProvider).available);

/// Products and their store-formatted prices. A failure is shown as "Store unavailable right now" with a way to
/// try again, never as a made-up price.
final storeOffersProvider = FutureProvider<List<StoreOffer>>(
  (ref) => ref.watch(storeRepositoryProvider).offers(),
  retry: (_, _) => null,
);

/// The entitlements the player holds (`StoreIds.noAds`, `StoreIds.supporterPack`).
///
/// Starts from the copy kept on the phone, so a paying player never sees an ad or a lock while the store wakes up,
/// or offline. [sync] and the store's change stream then keep it true and refresh the copy.
final storeEntitlementsProvider = NotifierProvider<StoreEntitlementsNotifier, Set<String>>(
  StoreEntitlementsNotifier.new,
);

class StoreEntitlementsNotifier extends Notifier<Set<String>> {
  static const cacheKey = 'store.entitlements_v1';

  @override
  Set<String> build() {
    final subscription = ref.watch(storeRepositoryProvider).entitlementChanges.listen(_update);
    ref.onDispose(() => unawaited(subscription.cancel()));
    return _cached();
  }

  Set<String> _cached() {
    try {
      return ref.read(sharedPreferencesProvider).getStringList(cacheKey)?.toSet() ?? const {};
    } on Object {
      // Unreadable storage means "owns nothing yet"; the store answers a moment later.
      return const {};
    }
  }

  /// Asks the store what the player owns. Safe to call unawaited at any time: offline or failing, the cached answer
  /// stays, because a player who paid must not lose it to a bad connection.
  Future<void> sync() async {
    final store = ref.read(storeRepositoryProvider);
    if (!store.available) return;
    try {
      _update(await store.entitlements());
    } on Object catch (e) {
      debugPrint('Store: could not read entitlements: $e');
    }
  }

  void _update(Set<String> owned) {
    if (setEquals(owned, state)) return;
    state = owned;
    try {
      unawaited(ref.read(sharedPreferencesProvider).setStringList(cacheKey, owned.toList()));
    } on Object catch (e) {
      debugPrint('Store: could not cache entitlements: $e');
    }
  }
}
