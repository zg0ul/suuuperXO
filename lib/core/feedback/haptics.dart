import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';

/// Haptic vocabulary for the whole app, gated by the player's haptics setting.
/// Keep call sites semantic (`select`, `place`, `capture`, `reset`) so intensity is tuned here.
class Haptics {
  const Haptics(this._enabled);

  final bool _enabled;

  /// Navigation and toggles.
  void select() => _enabled ? HapticFeedback.selectionClick() : null;

  /// A confirmed mark lands on the board.
  void place() => _enabled ? HapticFeedback.lightImpact() : null;

  /// A small board is captured or the match ends.
  void capture() => _enabled ? HapticFeedback.mediumImpact() : null;

  /// Reset Rush: a capture wipes the open boards.
  void reset() => _enabled ? HapticFeedback.heavyImpact() : null;
}

final hapticsProvider = Provider<Haptics>((ref) => Haptics(ref.watch(appSettingsProvider.select((s) => s.haptics))));
