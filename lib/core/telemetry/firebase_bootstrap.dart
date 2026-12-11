import 'package:firebase_core/firebase_core.dart';

Future<void>? _init;

/// Initializes the default Firebase app once. Shared by startup telemetry and the lazy
/// online-play connect, so a concurrent second call awaits the first instead of racing
/// into a duplicate-app error.
Future<void> ensureFirebaseInitialized(FirebaseOptions options) {
  if (Firebase.apps.isNotEmpty) return Future.value();
  return _init ??= Firebase.initializeApp(options: options).then(
    (_) {},
    onError: (Object e, StackTrace s) {
      _init = null; // allow a retry after a failed init
      Error.throwWithStackTrace(e, s);
    },
  );
}
