abstract final class RoomRoute {
  static const name = 'room';
  static const roomId = 'roomId';
  static const path = '/room/:$roomId';
}

/// Reached from the code field and from invite links. The screen sits under `/home`, and the router redirects each
/// flavor's link prefix there.
abstract final class JoinRoomRoute {
  static const name = 'join-room';
  static const code = 'code';
  static const path = '/join/:$code';
  static const underHome = 'join/:$code';

  /// The address of an invite link with its own prefix, such as `/staging/join`.
  static String under(String prefix) => '$prefix/:$code';
}
