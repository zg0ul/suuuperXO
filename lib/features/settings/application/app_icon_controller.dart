import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/settings/data/platform_app_icon_service.dart';
import 'package:suuuperxo/features/settings/domain/app_icon.dart';

final appIconServiceProvider = Provider<AppIconService>((ref) => const PlatformAppIconService());

/// The launcher icon in use; null when the device cannot change it.
final appIconProvider = AsyncNotifierProvider<AppIconController, AppIcon?>(
  AppIconController.new,
  retry: (_, _) => null,
);

class AppIconController extends AsyncNotifier<AppIcon?> {
  bool _changing = false;

  @override
  Future<AppIcon?> build() => ref.watch(appIconServiceProvider).current();

  /// False when the system refused; the previous icon then stays selected.
  Future<bool> select(AppIcon icon) async {
    if (_changing || state.value == icon) return true;
    _changing = true;
    try {
      await ref.read(appIconServiceProvider).change(icon);
      if (ref.mounted) state = AsyncData(icon);
      return true;
    } on Exception {
      return false;
    } finally {
      _changing = false;
    }
  }
}
