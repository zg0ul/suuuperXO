import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:hooks_riverpod/hooks_riverpod.dart';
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

/// What a player sends us to find their purchases (see [StoreRepository.supportId]). Null hides the row in Settings.
final supportIdProvider = FutureProvider<String?>((ref) => ref.watch(storeRepositoryProvider).supportId());

/// Products and their store-formatted prices. A failure is shown as "Store unavailable right now" with a way to
/// try again, never as a made-up price.
final storeOffersProvider = FutureProvider<List<StoreOffer>>(
  (ref) => ref.watch(storeRepositoryProvider).offers(),
  retry: (_, _) => null,
);

/// The entitlements the player holds (`StoreIds.noAds`, `StoreIds.supporterPack`).
///
/// Empty until the store answers, a moment after launch. Nothing is saved on the phone: a saved list could be edited to
/// unlock everything. Wait for [StoreEntitlementsNotifier.ready] before doing something a paying player must not see.
final storeEntitlementsProvider = NotifierProvider<StoreEntitlementsNotifier, Set<String>>(
  StoreEntitlementsNotifier.new,
);

class StoreEntitlementsNotifier extends Notifier<Set<String>> {
  Future<bool>? _ready;

  @override
  Set<String> build() {
    final subscription = ref.watch(storeRepositoryProvider).entitlementChanges.listen(_update);
    ref.onDispose(() => unawaited(subscription.cancel()));
    return const {};
  }

  /// Completes with true once the store has answered for the first time. False means it failed, so ownership is still
  /// unknown; the next call asks again. Never throws.
  Future<bool> get ready => _ready ??= sync().then((known) {
    if (!known) _ready = null;
    return known;
  });

  /// Asks the store what the player owns. Safe to call unawaited at any time: when it fails, the last answer stays
  /// and this returns false.
  Future<bool> sync() async {
    final store = ref.read(storeRepositoryProvider);
    if (!store.available) return true;
    try {
      _update(await store.entitlements());
      return true;
    } on Object catch (e) {
      debugPrint('Store: could not read entitlements: $e');
      return false;
    }
  }

  void _update(Set<String> owned) {
    if (!setEquals(owned, state)) state = owned;
  }
}
