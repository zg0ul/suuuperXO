import 'package:flutter/services.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';

/// Answered by `MainActivity.kt` on Android and `AppDelegate.swift` on iOS.
class PlatformAppIconService implements AppIconService {
  const PlatformAppIconService();

  static const channel = MethodChannel('suuuperxo/app_icon');

  @override
  Future<AppIcon?> current() async {
    try {
      return AppIcon.values.asNameMap()[await channel.invokeMethod<String>('current')];
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> change(AppIcon icon) => channel.invokeMethod<void>('change', icon.name);
}
