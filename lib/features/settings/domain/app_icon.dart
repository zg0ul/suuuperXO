/// The launcher icons a player can pick. [zoom] is the one the app ships with.
///
/// Each name is also a contract with `assets/icon/`, `AndroidManifest.xml`, `LauncherIcons.kt` and the Xcode
/// asset catalog. `test/features/settings/app_icon_test.dart` fails when they disagree.
enum AppIcon {
  zoom,
  pop,
  board;

  String get asset => 'assets/icon/$name.svg';
}

/// The operating system remembers the chosen icon, so the app never stores it.
abstract interface class AppIconService {
  /// The icon in use, or null when this device cannot change it.
  Future<AppIcon?> current();

  /// Throws when the system refuses the change.
  Future<void> change(AppIcon icon);
}
