import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Back to whatever opened this screen, or Home when nothing did.
void leaveScreen(BuildContext context) => context.canPop() ? context.pop() : context.go('/home');
