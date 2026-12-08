import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';

/// Chunky on/off switch. Announces itself as a toggle; place it inside a labelled row.
class StickerToggle extends ConsumerWidget {
  const StickerToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  static const _width = 56.0;
  static const _height = 32.0;
  static const _knob = 18.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160);
    void toggle() {
      ref.read(hapticsProvider).select();
      onChanged(!value);
    }

    return Semantics(
      toggled: value,
      onTap: toggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOut,
          width: _width,
          height: _height,
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            color: value ? AppTheme.teal : AppTheme.disabledFill,
            borderRadius: BorderRadius.circular(_height),
            border: Border.all(color: AppTheme.ink, width: 3),
          ),
          child: AnimatedAlign(
            duration: duration,
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: _knob,
              height: _knob,
              decoration: BoxDecoration(color: value ? AppTheme.ink : AppTheme.muted, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}
