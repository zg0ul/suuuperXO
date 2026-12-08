import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled fonts are OFL: their licences must ship with the app and show on the licences page.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (packages, asset) in const [
      (['Fredoka'], 'assets/fonts/fredoka/OFL.txt'),
      (['Space Grotesk'], 'assets/google_fonts/spacegrotesk-OFL.txt'),
      (['JetBrains Mono'], 'assets/google_fonts/jetbrainsmono-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks(packages, await rootBundle.loadString(asset));
    }
  });
}
