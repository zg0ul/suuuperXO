import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';

void main() {
  test('App Check uses debug providers in debug builds and DeviceCheck or Play Integrity otherwise', () {
    final debug = FirebaseRoomClient.appCheckProviders(debug: true);
    expect(debug.apple, isA<AppleDebugProvider>());
    expect(debug.android, isA<AndroidDebugProvider>());
    final release = FirebaseRoomClient.appCheckProviders(debug: false);
    expect(release.apple, isA<AppleDeviceCheckProvider>());
    expect(release.android, isA<AndroidPlayIntegrityProvider>());
  });

  test('each flavor connects to its own registered project and app', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final (platform, prodAppId) in [
      (TargetPlatform.android, '1:211187181566:android:f49005ab97deef5ce7c2af'),
      (TargetPlatform.iOS, '1:211187181566:ios:5153b5ef4224ba4fe7c2af'),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(FirebaseRoomClient.cloudOptionsFor('dev').projectId, 'suuuperxo-dev');
      expect(FirebaseRoomClient.cloudOptionsFor('staging').projectId, 'suuuperxo-dev');
      final prod = FirebaseRoomClient.cloudOptionsFor('prod');
      expect(prod.projectId, 'suuuperxo');
      expect(prod.appId, prodAppId);
    }
  });

  test('unknown and unflavored builds refuse to connect instead of falling back to dev', () {
    expect(() => FirebaseRoomClient.cloudOptionsFor(null), throwsStateError);
    expect(() => FirebaseRoomClient.cloudOptionsFor('other'), throwsStateError);
  });

  test('the app tells the server every variant it can play', () {
    expect(FirebaseRoomClient.supportedVariants, ['classic', 'reset_rush']);
  });

  test('a server that ignored the variant is caught instead of opening a Classic room in its place', () {
    const receipt = {'roomId': 'r', 'revision': 1, 'matchId': null, 'version': null};
    // A server from before variants echoes nothing: fine for Classic, wrong for anything else.
    expect(FirebaseRoomClient.appliedVariant(receipt, GameVariant.classic), isTrue);
    expect(FirebaseRoomClient.appliedVariant(receipt, GameVariant.resetRush), isFalse);
    expect(FirebaseRoomClient.appliedVariant({...receipt, 'variant': 'reset_rush'}, GameVariant.resetRush), isTrue);
    expect(FirebaseRoomClient.appliedVariant({...receipt, 'variant': 'classic'}, GameVariant.resetRush), isFalse);
  });

  test('a watched room the rules no longer let you read is reported as gone', () {
    // Rules deny reads of a deleted room, because they check its members.
    Object code(Object error) => switch (FirebaseRoomClient.watchFailure(error)) {
      RoomFailure(:final code) => code,
      final other => other,
    };
    expect(code(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')), 'room_gone');
    expect(code(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')), 'unavailable');
    expect(code(const RoomFailure('room_gone')), 'room_gone');
  });
}
