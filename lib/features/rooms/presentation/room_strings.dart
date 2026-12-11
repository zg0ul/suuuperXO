import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/l10n/l10n.dart';

extension RoomStrings on AppLocalizations {
  String roomRulesLabel(int? turnSeconds) => turnSeconds == null ? roomUntimed : roomTimed(turnSeconds);

  String roomError(RoomError error) => switch (error) {
    RoomError.unavailable => roomUnavailable,
    RoomError.invalidCode => roomInvalidCode,
    RoomError.expiredInvite => roomExpired,
    RoomError.full => roomFull,
    RoomError.forbidden => roomForbidden,
    RoomError.tooManyAttempts => roomRateLimited,
    RoomError.outOfDate => roomOutOfDate,
    RoomError.closed => roomClosed,
    RoomError.unexpected => roomUnexpected,
  };
}
