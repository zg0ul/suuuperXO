import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Loads the bundled Space Grotesk / JetBrains Mono once, before any test, so their asynchronous
/// load never completes mid-test (which would leave a pending frame callback after teardown).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
    GoogleFonts.spaceGrotesk(fontWeight: weight);
  }
  for (final weight in [FontWeight.w400, FontWeight.w500, FontWeight.w700]) {
    GoogleFonts.jetBrainsMono(fontWeight: weight);
  }
  await GoogleFonts.pendingFonts();
  await testMain();
}
