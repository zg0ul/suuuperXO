import 'package:flutter/foundation.dart';

/// Which RevenueCat project key a build uses, per flavor.
///
/// - dev and staging **debug** builds use RevenueCat's Test Store: purchases succeed without a real store or money.
/// - prod uses the iOS App Store key, in debug builds too (Apple's sandbox).
/// - Android, and dev or staging profile or release builds, have no store, so the purchase UI is hidden.
///
/// Debug, not "not release": a profile build compiles iOS natively as Release, and RevenueCat aborts any such build
/// that uses a Test Store key (a launch crash, found on a staging profile build on 2026-12-16).
class StoreConfig {
  const StoreConfig({required this.apiKey, required this.isTestStore});

  final String apiKey;
  final bool isTestStore;

  // Public SDK keys, safe to ship. An empty key means "no store", never another flavor's key
  // (see docs/environments.md#in-app-purchases-revenuecat). The App Store key waits on the In-App Purchase key.
  static const _testStoreKey = 'test_RgFQhMtXhvobaMLPnvJrHpTbrxF';
  static const _iosAppStoreKey = '';

  static const _testStore = StoreConfig(apiKey: _testStoreKey, isTestStore: true);
  static const _iosAppStore = StoreConfig(apiKey: _iosAppStoreKey, isTestStore: false);

  /// `null` means this build has no store.
  static StoreConfig? forFlavor(String? flavor, TargetPlatform platform, {bool debug = kDebugMode}) {
    if (platform != TargetPlatform.iOS) return null;
    return switch (flavor) {
      'dev' || 'staging' => debug ? _testStore : null,
      'prod' => _iosAppStore,
      _ => null,
    };
  }

  /// Whether a key is actually filled in.
  bool get hasKey => apiKey.isNotEmpty;
}
