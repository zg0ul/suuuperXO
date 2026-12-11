/// Geometry shared by every "sticker" component: ink border plus a solid, blur-free offset shadow.
abstract final class AppSticker {
  static const border = 3.0;
  static const radiusSm = 16.0;
  static const radius = 22.0;
  static const radiusLg = 26.0;
  static const shadowSm = 3.0;
  static const shadow = 5.0;
  static const shadowLg = 7.0;
  static const pressDrop = 4.0;
  static const pressDuration = Duration(milliseconds: 90);
}
