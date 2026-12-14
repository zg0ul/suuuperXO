import 'dart:async';
import 'dart:ui';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';

/// The language the player picked in Settings, or null to follow the phone. The phone's choice includes its
/// per-app language setting (iOS Settings → Apps, Android 13+ App languages), so null still respects that.
final appLanguageProvider = NotifierProvider<AppLanguageNotifier, Locale?>(AppLanguageNotifier.new);

class AppLanguageNotifier extends Notifier<Locale?> {
  static const storageKey = 'settings.language';

  static const english = Locale('en');
  static const arabic = Locale('ar');

  /// Languages the player can pick. Keep in step with the ARB files in `lib/l10n/`.
  static const choices = [english, arabic];

  @override
  Locale? build() {
    final stored = ref.read(sharedPreferencesProvider).get(storageKey);
    // An unknown or wrong-typed value, such as a language that was later removed, falls back to the phone.
    return choices.where((l) => l.languageCode == stored).firstOrNull;
  }

  void select(Locale? language) {
    state = language;
    final prefs = ref.read(sharedPreferencesProvider);
    unawaited(language == null ? prefs.remove(storageKey) : prefs.setString(storageKey, language.languageCode));
  }
}
