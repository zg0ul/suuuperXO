import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/rooms/data/firebase_room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart' as stats;
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

/// Reads the server-written `players/{uid}/results/{matchId}` documents of the stored Firebase user.
class FirebaseResultsSource implements OnlineResultsSource {
  @override
  Future<List<OnlineResult>?> fetchRecent(int limit, {bool Function(String matchId)? skip}) async {
    if (!await FirebaseRoomClient.hasSession()) return null;
    final (auth, firestore) = await FirebaseRoomClient.backend();
    // Emits the restored user (or null) once; never signs in, so Stats cannot create an account.
    final user = await auth.authStateChanges().first;
    if (user == null) return null;

    final query = await firestore
        .collection('players/${user.uid}/results')
        .orderBy('completedAtMs', descending: true)
        .limit(limit)
        .get();
    final results = <OnlineResult>[];
    for (final doc in query.docs) {
      final data = doc.data();
      final outcome = data['outcome'];
      final completedAtMs = data['completedAtMs'];
      final roomId = data['roomId'];
      if (outcome is! Map || completedAtMs is! int || roomId is! String || (skip?.call(doc.id) ?? false)) continue;
      if (outcome['reason'] == 'expired') continue;
      // A variant this build does not know is left out, not counted as Classic; the rest still sync.
      final variant = storedVariant(data);
      if (variant == null) continue;
      final winner = outcome['winner'];
      final mark = user.uid == data['xUid'] ? 'X' : (user.uid == data['oUid'] ? 'O' : null);
      if (mark == null) continue;
      final (turnSeconds, moveCount) = storedDetails(data) ?? await _roomDetails(firestore, roomId, doc.id);
      results.add(
        OnlineResult(
          matchId: doc.id,
          completedAt: DateTime.fromMillisecondsSinceEpoch(completedAtMs),
          outcome: winner == null
              ? stats.MatchOutcome.draw
              : (winner == mark ? stats.MatchOutcome.win : stats.MatchOutcome.loss),
          turnSeconds: turnSeconds,
          moveCount: moveCount,
          variant: variant,
        ),
      );
    }
    return results;
  }

  /// Results written before 2026-12-14 carry no mode or move count, so read the room (participants may). If the
  /// room has moved on to a rematch or is gone, fall back to classic with an unknown (0) move count.
  Future<(int?, int)> _roomDetails(FirebaseFirestore firestore, String roomId, String matchId) async {
    try {
      final data = (await firestore.collection('rooms').doc(roomId).get()).data();
      if (data == null) return (null, 0);
      final room = RoomSnapshot.fromWire(data);
      final match = room.match;
      final moves = match != null && match.id == matchId ? match.game.moveCount : 0;
      return (room.turnSeconds, moves);
    } on Object {
      return (null, 0);
    }
  }
}

/// The rules a result was played under: Classic when it carries none (the server writes one only for other
/// variants), null for a variant this build does not know.
GameVariant? storedVariant(Map<String, Object?> data) => GameVariant.fromWire(data['variant']);

/// The turn clock (null for Classic) and move count the server stores with each result since 2026-12-14, or null
/// for an older result without them.
(int?, int)? storedDetails(Map<String, Object?> data) {
  final moves = data['moveCount'];
  final seconds = data['turnSeconds'];
  if (moves is! int || !data.containsKey('turnSeconds') || (seconds != null && seconds is! int)) return null;
  return (seconds as int?, moves);
}
