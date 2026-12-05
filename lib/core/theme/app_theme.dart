import 'package:material_ui/material_ui.dart';

class AppTheme {
  // Backgrounds
  static const Color bg = Color(0xFF0D0F1A);
  static const Color surface = Color(0xFF161A2E);
  static const Color surface2 = Color(0xFF1E2340);

  // Borders / overlays
  static const Color border = Color(0x14FFFFFF); // 8% white
  static const Color overlay = Color(0xB20D0F1A); // 70% bg

  // Text
  static const Color textPrimary = Color(0xEBFFFFFF); // 92% white
  static const Color textSecondary = Color(0x7AFFFFFF); // 48% white

  // Accent
  static const Color amber = Color(0xFFFFB347);
  static const Color amberDim = Color(0x2FFFB347); // 18%
  static const Color success = Color(0xFF34D399);

  // Player defaults (from design TWEAK_DEFAULTS)
  static const Color xDefault = Color(0xFF00D4AA); // teal
  static const Color oDefault = Color(0xFFFF6B9D); // pink

  static Color xDim(Color c) => c.withValues(alpha: 0.18);
  static Color oDim(Color c) => c.withValues(alpha: 0.18);
  static Color withAlpha8(Color c) => c.withValues(alpha: 0.08);
  static Color withAlpha18(Color c) => c.withValues(alpha: 0.18);
  static Color withAlpha28(Color c) => c.withValues(alpha: 0.28);
  static Color withAlpha33(Color c) => c.withValues(alpha: 0.20);

  static ThemeData get theme => ThemeData(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          surface: surface,
          primary: xDefault,
          onSurface: textPrimary,
        ),
      );
}
