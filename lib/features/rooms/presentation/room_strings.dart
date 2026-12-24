import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/presentation/variant_copy.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/l10n/l10n.dart';

extension RoomStrings on AppLocalizations {
  /// "Classic · No turn limit" or "Speed · 30 seconds per turn", as rooms always said; other variants lead with their
  /// name, as in "Reset Rush · 30 seconds per turn".
  String roomRulesLabel(int? turnSeconds, {GameVariant variant = GameVariant.classic}) {
    if (variant == GameVariant.classic) return turnSeconds == null ? roomUntimed : roomTimed(turnSeconds);
    final name = variantName(this, variant);
    return turnSeconds == null ? roomRulesVariant(name) : roomRulesVariantTimed(name, turnSeconds);
  }

  String roomError(RoomError error) => switch (error) {
    RoomError.unavailable => roomUnavailable,
    RoomError.invalidCode => roomInvalidCode,
    RoomError.expiredInvite => roomExpired,
    RoomError.full => roomFull,
    RoomError.forbidden => roomForbidden,
    RoomError.tooManyAttempts => roomRateLimited,
    RoomError.outOfDate => roomOutOfDate,
    RoomError.unsupportedVariant => roomUnsupportedVariant,
    RoomError.variantUnavailable => roomVariantUnavailable,
    RoomError.closed => roomClosed,
    RoomError.unexpected => roomUnexpected,
  };
}
