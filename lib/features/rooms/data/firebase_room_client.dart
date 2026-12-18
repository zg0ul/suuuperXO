import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/core/telemetry/firebase_bootstrap.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/firebase_options.dart';

class FirebaseRoomClient implements RoomClient {
  FirebaseRoomClient._({
    required this.uid,
    required SharedPreferences preferences,
    required this._firestore,
    required this._functions,
    required this._functionsBase,
  }) : _preferences = preferences,
       _activeRoomId = preferences.getString(_roomKey(uid));

  static const _activeRoomPrefix = 'rooms.active.';
  static const _emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

  /// Must match `REGION` in functions/src/options.ts.
  static const _functionsRegion = 'europe-west1';

  /// Dev-only HTTPS origin (e.g. a tunnel) in front of the Functions emulator.
  /// iOS refuses to attach auth tokens to plain-HTTP non-loopback hosts, so a
  /// physical iPhone cannot call the emulator over the LAN without it.
  static const _functionsOrigin = String.fromEnvironment('FUNCTIONS_ORIGIN');

  final SharedPreferences _preferences;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final Uri? _functionsBase;
  @override
  final String uid;
  String? _activeRoomId;
  Future<void> _activeRoomWrite = Future.value();

  @override
  String? get activeRoomId => _activeRoomId;

  static String _roomKey(String uid) => '$_activeRoomPrefix$uid';

  static const _sessionKey = 'rooms.session';

  static Future<(FirebaseAuth, FirebaseFirestore)>? _backend;

  /// Initializes Firebase (and wires the emulators) once. Never signs in.
  static Future<(FirebaseAuth, FirebaseFirestore)> backend() =>
      _backend ??= _initBackend().onError((Object error, StackTrace stack) {
        _backend = null; // let a later call retry
        Error.throwWithStackTrace(error, stack);
      });

  static Future<(FirebaseAuth, FirebaseFirestore)> _initBackend() async {
    final emulator = _emulatorHost.trim();
    final FirebaseApp app;
    if (emulator.isEmpty) {
      await ensureFirebaseInitialized(cloudOptionsFor(appFlavor));
      app = Firebase.app();
      await _activateAppCheck(app);
    } else {
      // A named app: the native Crashlytics config already claims the default one with the cloud project.
      app = await Firebase.initializeApp(name: 'emulator', options: _demoOptions);
    }
    final auth = FirebaseAuth.instanceFor(app: app);
    final firestore = FirebaseFirestore.instanceFor(app: app);
    if (emulator.isNotEmpty) {
      await auth.useAuthEmulator(_hostOnly(emulator), 9099);
      firestore.useFirestoreEmulator(_hostOnly(emulator), 8080);
    }
    return (auth, firestore);
  }

  /// Debug providers in debug builds; DeviceCheck on iOS (App Attest would need a new entitlement
  /// and a regenerated provisioning profile) and Play Integrity on Android otherwise.
  @visibleForTesting
  static ({AppleAppCheckProvider apple, AndroidAppCheckProvider android}) appCheckProviders({required bool debug}) =>
      debug
      ? (apple: const AppleDebugProvider(), android: const AndroidDebugProvider())
      : (apple: const AppleDeviceCheckProvider(), android: const AndroidPlayIntegrityProvider());

  /// Enforcement is off server-side, so a failure here must not stop online play.
  static Future<void> _activateAppCheck(FirebaseApp app) async {
    final providers = appCheckProviders(debug: kDebugMode);
    try {
      await FirebaseAppCheck.instanceFor(app: app)
          .activate(providerApple: providers.apple, providerAndroid: providers.android);
    } on Object catch (error) {
      debugPrint('App Check activation failed: $error');
    }
  }

  /// True when this device has played online before, so a Firebase user may already be stored.
  /// Reads only local preferences: offline and same-device play must never initialize Firebase.
  static Future<bool> hasSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_sessionKey) || prefs.getKeys().any((k) => k.startsWith(_activeRoomPrefix));
  }

  /// Initializes Firebase lazily and signs in anonymously only when no user exists.
  static Future<RoomClient> connect() async {
    final emulator = _emulatorHost.trim();
    final (auth, firestore) = await backend();
    final User user;
    try {
      user = await _signedInUser(auth);
    } on FirebaseAuthException catch (error) {
      throw RoomFailure(error.code);
    }

    final functions = FirebaseFunctions.instanceFor(app: auth.app, region: _functionsRegion);
    final origin = _functionsOrigin.trim();
    if (emulator.isNotEmpty && origin.isEmpty) functions.useFunctionsEmulator(_hostOnly(emulator), 5001);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_sessionKey, user.uid);
    return FirebaseRoomClient._(
      uid: user.uid,
      preferences: preferences,
      firestore: firestore,
      functions: functions,
      functionsBase: origin.isEmpty ? null : _functionsBaseUri(origin, auth.app.options.projectId),
    );
  }

  /// Firebase project per build flavor. Staging shares `suuuperxo-dev` until it gets its
  /// own project; prod uses its separate production project.
  @visibleForTesting
  static FirebaseOptions cloudOptionsFor(String? flavor) => switch (flavor) {
    'dev' || 'staging' || 'prod' => DefaultFirebaseOptions.forFlavor(flavor),
    _ => throw StateError(
      'No Firebase project is configured for flavor "$flavor". Build with --flavor dev, staging, or prod.',
    ),
  };

  static Uri _functionsBaseUri(String origin, String projectId) {
    final uri = Uri.parse(origin.endsWith('/') ? origin : '$origin/');
    if (uri.scheme != 'https') throw ArgumentError.value(origin, 'FUNCTIONS_ORIGIN', 'must use https');
    // Emulator path layout: /<project>/<region>/<function>.
    return uri.resolve('$projectId/$_functionsRegion/');
  }

  /// Codes meaning the restored account no longer exists server-side, so a fresh
  /// guest session is the only way forward. `user-disabled` is deliberately absent:
  /// replacing a disabled account would bypass the ban.
  static const _goneAccountCodes = {'user-not-found', 'user-token-expired', 'invalid-user-token'};

  /// Returns a usable user, replacing a restored session whose account was deleted.
  ///
  /// Without this check the stale user keeps failing every callable with an opaque
  /// `unknown` error. Network failures keep the session so offline launches don't
  /// discard the player's identity.
  static Future<User> _signedInUser(FirebaseAuth auth) async {
    final restored = auth.currentUser;
    if (restored != null) {
      try {
        await restored.reload();
        return restored;
      } on FirebaseAuthException catch (error) {
        if (!_goneAccountCodes.contains(error.code)) rethrow;
        await auth.signOut();
      }
    }
    final user = (await auth.signInAnonymously()).user;
    if (user == null) throw const RoomFailure('unauthenticated');
    return user;
  }

  static FirebaseOptions get _demoOptions => FirebaseOptions(
    // Fake, but shaped like a real key: Android Firebase Installations (used by
    // Functions) rejects keys not matching `A[\w-]{38}`, failing every callable
    // with `unknown` even though the Auth emulator accepts any value.
    apiKey: 'AIzaSyDemoKeyForLocalFirebaseEmulator00',
    appId: kIsWeb
        ? '1:1234567890:web:1234567890abcdef'
        : switch (defaultTargetPlatform) {
            TargetPlatform.iOS || TargetPlatform.macOS => '1:1234567890:ios:1234567890abcdef',
            _ => '1:1234567890:android:1234567890abcdef',
          },
    messagingSenderId: '1234567890',
    projectId: 'demo-suuuperxo',
  );

  static String _hostOnly(String configuredHost) {
    final uri = Uri.parse('http://${configuredHost.trim()}');
    if (uri.host.isEmpty) throw ArgumentError.value(configuredHost, 'FIREBASE_EMULATOR_HOST');
    return uri.host;
  }

  @override
  Future<void> saveActiveRoom(String? roomId) => _writeActiveRoom(roomId);

  @override
  Future<void> deleteOnlineData() async {
    await _call('deleteMyData', {});
    final (auth, _) = await backend();
    await auth.signOut();
    await _writeActiveRoom(null);
    await _preferences.remove(_sessionKey);
  }

  @override
  Future<void> clearActiveRoom(String roomId) => _writeActiveRoom(null, expectedRoom: roomId);

  Future<void> _writeActiveRoom(String? roomId, {String? expectedRoom}) {
    final write = _activeRoomWrite.then((_) async {
      if (expectedRoom != null && _activeRoomId != expectedRoom) return;
      final key = _roomKey(uid);
      final saved = roomId == null ? await _preferences.remove(key) : await _preferences.setString(key, roomId);
      if (!saved) throw const RoomFailure('local-storage');
      _activeRoomId = roomId;
    });
    _activeRoomWrite = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  @override
  Stream<RoomUpdate> watchRoom(String roomId) => _firestore
      .collection('rooms')
      .doc(roomId)
      .snapshots(includeMetadataChanges: true)
      .map((document) {
        final data = document.data();
        if (!document.exists || data == null) throw const RoomFailure('room_gone');
        return RoomUpdate(snapshot: RoomSnapshot.fromWire(data), fromCache: document.metadata.isFromCache);
      })
      .transform(
        StreamTransformer<RoomUpdate, RoomUpdate>.fromHandlers(
          handleError: (error, stack, sink) => sink.addError(watchFailure(error), stack),
        ),
      );

  /// The server purges closed rooms, and the rules check a room's members before allowing a read, so watching
  /// a purged room ends in `permission-denied`. Both that and a missing document mean the room is gone.
  @visibleForTesting
  static Object watchFailure(Object error) => switch (error) {
    FirebaseException(code: 'permission-denied' || 'not-found') => const RoomFailure('room_gone'),
    FirebaseException(:final code) => RoomFailure(code),
    _ => error,
  };

  @override
  Future<int> getRoomClock(String roomId) async {
    final result = await _call('getRoomClock', {'roomId': roomId});
    final serverNowMs = result['serverNowMs'];
    if (serverNowMs is! int) throw const FormatException('Invalid room clock response');
    return serverNowMs;
  }

  /// Every variant this build can play. The server refuses a room of any other, so an older app never plays a newer
  /// variant under the wrong rules. Apps from before variants send nothing, which the server reads as Classic only.
  @visibleForTesting
  static final supportedVariants = List<String>.unmodifiable(GameVariant.values.map((variant) => variant.wire));

  @override
  Future<RoomPreview> previewRoom(String code) async {
    final result = await _call('previewRoom', {'code': code, 'supportedVariants': supportedVariants});
    final hostCharacter = characterFromWire(result['hostCharacter']);
    // Absent before variants existed, which means Classic; an unknown id stays null so the invitation asks to update.
    final variant = GameVariant.fromWire(result['variant']);
    if (result['mode'] == 'classic') return (turnSeconds: null, hostCharacter: hostCharacter, variant: variant);
    final turnSeconds = result['turnSeconds'];
    if (result['mode'] != 'speed' || turnSeconds is! int) {
      throw const FormatException('Invalid room preview response');
    }
    return (turnSeconds: turnSeconds, hostCharacter: hostCharacter, variant: variant);
  }

  @override
  Future<RoomReceipt> createRoom({
    required String commandId,
    required int? turnSeconds,
    required String character,
    required GameVariant variant,
  }) async {
    final result = await _call('createRoom', {
      'commandId': commandId,
      'turnSeconds': turnSeconds,
      'character': character,
      'variant': variant.wire,
    });
    final receipt = RoomReceipt.fromWire(result);
    if (!appliedVariant(result, variant)) {
      // A server from before variants ignored the field and opened a Classic room. Close it so nobody joins a match
      // under rules the host did not pick; it would expire unseen anyway.
      try {
        await leaveRoom(commandId: newRoomCommandId(), roomId: receipt.roomId);
      } on Exception {
        // Best-effort: the server closes unused rooms after a day.
      }
      throw const RoomFailure('unknown_variant');
    }
    return receipt;
  }

  /// Whether the server opened the room as [requested]. Servers from before variants do not echo one, and their
  /// rooms are Classic, so only a Classic request is satisfied by that silence.
  @visibleForTesting
  static bool appliedVariant(Map<String, Object?> result, GameVariant requested) =>
      GameVariant.fromWire(result['variant']) == requested;

  @override
  Future<RoomReceipt> joinRoom({required String commandId, required String code, required String character}) =>
      _receipt('joinRoom', {
        'commandId': commandId,
        'code': code,
        'character': character,
        'supportedVariants': supportedVariants,
      });

  @override
  Future<RoomReceipt> startMatch({required String commandId, required String roomId}) =>
      _receipt('startMatch', {'commandId': commandId, 'roomId': roomId});

  @override
  Future<RoomReceipt> submitMove({
    required String commandId,
    required String roomId,
    required String matchId,
    required int expectedVersion,
    required int board,
    required int cell,
  }) => _receipt('submitMove', {
    'commandId': commandId,
    'roomId': roomId,
    'matchId': matchId,
    'expectedVersion': expectedVersion,
    'board': board,
    'cell': cell,
  });

  @override
  Future<RoomReceipt> resign({required String commandId, required String roomId, required String matchId}) =>
      _receipt('resign', {'commandId': commandId, 'roomId': roomId, 'matchId': matchId});

  @override
  Future<RoomReceipt> voteRematch({
    required String commandId,
    required String roomId,
    required String matchId,
    required bool accept,
  }) => _receipt('voteRematch', {'commandId': commandId, 'roomId': roomId, 'matchId': matchId, 'accept': accept});

  @override
  Future<RoomReceipt> leaveRoom({required String commandId, required String roomId}) =>
      _receipt('leaveRoom', {'commandId': commandId, 'roomId': roomId});

  Future<RoomReceipt> _receipt(String name, Map<String, Object?> data) async =>
      RoomReceipt.fromWire(await _call(name, data));

  Future<Map<String, Object?>> _call(String name, Map<String, Object?> data) async {
    try {
      final options = HttpsCallableOptions(timeout: const Duration(seconds: 12));
      final base = _functionsBase;
      final callable = base == null
          ? _functions.httpsCallable(name, options: options)
          : _functions.httpsCallableFromUri(base.resolve(name), options: options);
      final result = await callable.call<Map<String, dynamic>>(data);
      return Map<String, Object?>.from(result.data);
    } on FirebaseFunctionsException catch (error) {
      if (kDebugMode) debugPrint(error.message);
      final reason = error.message;
      throw RoomFailure(reason != null && RegExp(r'^[a-z]+(?:_[a-z]+)+$').hasMatch(reason) ? reason : error.code);
    }
  }
}
