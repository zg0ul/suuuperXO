import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:suuuperxo/core/telemetry/firebase_bootstrap.dart';
import 'package:suuuperxo/firebase_options.dart';

const _forceCrashlytics = bool.fromEnvironment('FORCE_CRASHLYTICS');
const _emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

/// Only dev and staging have Firebase apps; prod and unknown flavors never report.
bool telemetryFlavor(String? flavor) => flavor == 'dev' || flavor == 'staging';

/// Crash collection: dev/staging release builds, or debug builds with `force`
/// (`--dart-define=FORCE_CRASHLYTICS=true`). Never prod or unknown flavors.
bool crashCollectionEnabled({required String? flavor, required bool isDebug, bool force = false}) =>
    telemetryFlavor(flavor) && (!isDebug || force);

/// Initializes Firebase and Crashlytics for dev/staging. Call unawaited from `main`:
/// offline play and the first frame must never wait on this. Failures are logged only.
Future<void> initTelemetry() async {
  // Emulator runs use fake options inside the online client; nothing to report to.
  if (!telemetryFlavor(appFlavor) || _emulatorHost.trim().isNotEmpty) return;
  try {
    await ensureFirebaseInitialized(DefaultFirebaseOptions.forFlavor(appFlavor));
    final enabled = crashCollectionEnabled(flavor: appFlavor, isDebug: kDebugMode, force: _forceCrashlytics);
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(enabled);
    if (!enabled) return;
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(crashlytics.recordError(error, stack, fatal: true));
      return true;
    };
  } catch (e) {
    debugPrint('Telemetry init failed: $e');
  }
}
