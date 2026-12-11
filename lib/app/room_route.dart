abstract final class RoomRoute {
  static const name = 'room';
  static const roomId = 'roomId';
  static const path = '/room/:$roomId';
}

/// Reached from the code field and from invite links. The router also serves it under each flavor's link prefix.
abstract final class JoinRoomRoute {
  static const name = 'join-room';
  static const code = 'code';
  static const path = '/join/:$code';

  /// The same screen under an invite link's own prefix, such as `/staging/join`.
  static String under(String prefix) => '$prefix/:$code';
}
