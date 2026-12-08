import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/core/legal/font_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every bundled font licence is registered and loads from the asset bundle', () async {
    registerFontLicenses();
    final packages = <String>{};
    await for (final entry in LicenseRegistry.licenses) {
      packages.addAll(entry.packages);
      for (final p in entry.paragraphs) {
        expect(p.text, isNotEmpty);
      }
    }
    expect(packages, containsAll(['Fredoka', 'Space Grotesk', 'JetBrains Mono']));
  });
}
