import 'package:flutter/painting.dart';

abstract final class AppTypography {
  /// Bundled Fredoka (assets/fonts/fredoka), weights 500/600/700. Nothing is fetched at runtime.
  static const family = 'Fredoka';

  /// The one way to build a Fredoka style from a size token.
  static TextStyle style(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static const display = 40.0;
  static const buttonLarge = 26.0;
  static const metric = 36.0;
  static const micro = 8.0;
  static const badge = 9.0;
  static const caption = 10.0;
  static const labelSmall = 11.0;
  static const label = 12.0;
  static const bodySmall = 13.0;
  static const body = 14.0;
  static const bodyLarge = 15.0;
  static const titleSmall = 16.0;
  static const title = 18.0;
  static const titleLarge = 20.0;
  static const headlineSmall = 24.0;
  static const headline = 26.0;
  static const headlineLarge = 28.0;

  static const badgeTracking = 0.06 * badge;
  static const labelTracking = 0.08 * labelSmall;
  static const tabTracking = 0.1 * labelSmall;
  static const wordmarkTracking = 0.12 * label;

  static const wordmarkSmall = (title: 18.0, mark: 22.0);
  static const wordmarkMedium = (title: 32.0, mark: 36.0);
  static const wordmarkLarge = (title: 48.0, mark: 56.0);
}
