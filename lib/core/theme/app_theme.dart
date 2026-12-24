import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/theme/app_sticker.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';

class AppTheme {
  // Backgrounds
  static const Color bg = Color(0xFF0D0F1A);
  static const Color surface = Color(0xFF161A2E);
  static const Color surface2 = Color(0xFF1E2340);

  // Borders / overlays
  static const Color border = Color(0x14FFFFFF); // 8% white
  static const Color scrim = Color(0xD90D0F1A); // 85% ink, behind every popup: the app is already dark

  // Text
  static const Color textPrimary = Color(0xEBFFFFFF); // 92% white
  static const Color textSecondary = Color(0x7AFFFFFF); // 48% white

  // Accent
  static const Color amber = Color(0xFFFFB347);
  static const Color amberDim = Color(0x2FFFB347); // 18%
  static const Color success = Color(0xFF34D399);

  // Playful palette (the app chrome). `bg`/`surface` above stay for the game board.
  static const Color canvas = Color(0xFF1A1D3A);
  static const Color card = Color(0xFF232750);
  static const Color cardRaised = Color(0xFF2A2F5A);
  static const Color ink = Color(0xFF0D0F1A); // borders, shadows, text on bright fills
  static const Color yellow = Color(0xFFFFD15C); // the one primary action per screen
  static const Color periwinkle = Color(0xFF7C8CFF);
  static const Color muted = Color(0xFFB8BEE8);
  static const Color disabledFill = Color(0xFF3A4070);
  static const Color disabledInk = Color(0xFF8A90B0);
  // The disabled pair on a light surface (a light match theme), where the navy pair reads as a live dark button.
  static const Color disabledFillLight = Color(0xFFC5CCE0);
  static const Color disabledInkLight = Color(0xFF5E6588);
  static const Color pink = oDefault;
  static const Color teal = xDefault;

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
    fontFamily: AppTypography.family,
    scaffoldBackgroundColor: canvas,
    colorScheme: const ColorScheme.dark(surface: surface, primary: xDefault, onSurface: textPrimary),
    bottomSheetTheme: const BottomSheetThemeData(modalBarrierColor: scrim),
    // Snackbars float as a small sticker: raised card fill, ink border, rounded corners.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cardRaised,
      elevation: 0,
      contentTextStyle: AppTypography.style(AppTypography.bodyLarge, weight: FontWeight.w600, color: textPrimary),
      actionTextColor: yellow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSticker.radiusSm),
        side: const BorderSide(color: ink, width: AppSticker.border),
      ),
    ),
  );
}
