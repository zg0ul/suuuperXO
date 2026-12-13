import 'package:material_ui/material_ui.dart';

/// Marks a subtree that sits on a light background, such as a match on a light board theme. Shared widgets whose
/// usual colours are tuned for the dark app surfaces read it to pick colours that still show up.
class LightSurface extends InheritedWidget {
  const LightSurface({super.key, required super.child});

  /// Whether [context] sits on a light surface.
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LightSurface>() != null;

  @override
  bool updateShouldNotify(LightSurface oldWidget) => false;
}
