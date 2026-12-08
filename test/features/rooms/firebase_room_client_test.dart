import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';

void main() {
  test('dev and staging use the dev Firebase project', () {
    expect(FirebaseRoomClient.cloudOptionsFor('dev').projectId, 'suuuperxo-dev');
    expect(FirebaseRoomClient.cloudOptionsFor('staging').projectId, 'suuuperxo-dev');
  });

  test('prod and unflavored builds refuse to connect instead of falling back to dev', () {
    expect(() => FirebaseRoomClient.cloudOptionsFor('prod'), throwsStateError);
    expect(() => FirebaseRoomClient.cloudOptionsFor(null), throwsStateError);
  });
}
