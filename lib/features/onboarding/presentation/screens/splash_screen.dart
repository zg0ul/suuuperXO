import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/shared/widgets/app_btn.dart';
import 'package:suuuperxo/shared/widgets/logo_widget.dart';
import 'package:suuuperxo/shared/widgets/meta_bg_widget.dart';
import 'package:suuuperxo/core/theme/app_spacing.dart';
import 'package:suuuperxo/core/theme/app_typography.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'splash_screen_parts/splash_logo.dart';
part 'splash_screen_parts/onboarding_slides.dart';
part 'splash_screen_parts/force_diagram.dart';
part 'splash_screen_parts/meta_diagram.dart';

class SplashScreen extends HookConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = useState<int>(-1); // -1=splash, 0/1/2=slides
    final marks = ref.watch(accentColorsProvider);
    final xColor = marks.x;
    final oColor = marks.o;

    useEffect(() {
      final t = Timer(const Duration(milliseconds: 2200), () {
        // Returning players skip the slides; read (not watch) so finishing them can't re-trigger this.
        if (ref.read(onboardingDoneProvider)) {
          context.go('/home');
        } else {
          phase.value = 0;
        }
      });
      return t.cancel;
    }, const []);

    if (phase.value == -1) {
      return _SplashLogo();
    }

    void finish() {
      ref.read(onboardingDoneProvider.notifier).complete();
      context.go('/home');
    }

    return _OnboardingSlides(
      slideIdx: phase.value,
      xColor: xColor,
      oColor: oColor,
      onNext: () {
        if (phase.value < 2) {
          phase.value++;
        }
      },
      onSkip: finish,
      onDone: finish,
    );
  }
}

class _SlideData {
  final String title;
  final String? body;
  final Widget? visual;
  final bool isCta;

  const _SlideData({required this.title, required this.body, required this.visual, this.isCta = false});
}

class _ForcePainter extends CustomPainter {
  final Color xColor;
  final String cellLabel;
  final String boardLabel;
  final TextDirection textDirection;

  const _ForcePainter({
    required this.xColor,
    required this.cellLabel,
    required this.boardLabel,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Board 1 outline
    final boardPaint = Paint()
      ..color = xColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(10, 10, 90, 90), const Radius.circular(4)),
      boardPaint,
    );

    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 0.8;
    for (final v in [30.0, 50.0, 70.0]) {
      canvas.drawLine(Offset(12, v), Offset(98, v), gridPaint);
      canvas.drawLine(Offset(v, 12), Offset(v, 98), gridPaint);
    }

    // X in cell 3
    final xPaint = Paint()
      ..color = xColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(73, 13), const Offset(97, 33), xPaint);
    canvas.drawLine(const Offset(97, 13), const Offset(73, 33), xPaint);

    // Arrow
    final arrowPaint = Paint()
      ..color = AppTheme.amber
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(105, 55)
      ..quadraticBezierTo(130, 55, 138, 55);
    canvas.drawPath(path, arrowPaint);

    // Arrow head
    final arrowFill = Paint()..color = AppTheme.amber;
    final arrowPath = Path()
      ..moveTo(138, 48)
      ..lineTo(148, 55)
      ..lineTo(138, 62)
      ..close();
    canvas.drawPath(arrowPath, arrowFill);

    // Target board
    final targetPaint = Paint()
      ..color = AppTheme.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(152, 10, 58, 58), const Radius.circular(4)),
      targetPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(152, 10, 58, 58), const Radius.circular(4)),
      Paint()..color = AppTheme.surface2,
    );

    // Labels
    final textStyle = GoogleFonts.spaceGrotesk(fontSize: AppTypography.caption, color: AppTheme.textSecondary);
    final amberStyle = GoogleFonts.spaceGrotesk(fontSize: AppTypography.caption, color: AppTheme.amber);

    _drawText(canvas, cellLabel, const Offset(55, 110), textStyle);
    _drawText(canvas, boardLabel, const Offset(181, 78), amberStyle);
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, Offset(offset.dx - tp.width / 2, offset.dy));
  }

  @override
  bool shouldRepaint(_ForcePainter old) =>
      old.xColor != xColor ||
      old.cellLabel != cellLabel ||
      old.boardLabel != boardLabel ||
      old.textDirection != textDirection;
}

class _MetaPainter extends CustomPainter {
  final Color xColor;
  final Color oColor;

  const _MetaPainter({required this.xColor, required this.oColor});

  static const _winners = ['X', 'O', null, 'O', 'X', null, null, null, 'X'];

  @override
  void paint(Canvas canvas, Size size) {
    for (int row = 0; row < 3; row++) {
      for (int col = 0; col < 3; col++) {
        final idx = row * 3 + col;
        final winner = _winners[idx];
        final x = col * 60.0 + 4;
        final y = row * 60.0 + 4;
        final isWin = idx == 0 || idx == 4 || idx == 8;

        // Board bg
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 52, 52), const Radius.circular(2)),
          Paint()
            ..color = winner == 'X'
                ? xColor.withValues(alpha: 0.13)
                : winner == 'O'
                ? oColor.withValues(alpha: 0.13)
                : AppTheme.surface,
        );

        // Border
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 52, 52), const Radius.circular(2)),
          Paint()
            ..color = isWin ? AppTheme.amber : Colors.white.withValues(alpha: 0.1)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isWin ? 2 : 1,
        );

        // Symbol
        if (winner == 'X') {
          final p = Paint()
            ..color = xColor
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round;
          canvas.drawLine(Offset(x + 12, y + 12), Offset(x + 40, y + 40), p);
          canvas.drawLine(Offset(x + 40, y + 12), Offset(x + 12, y + 40), p);
        } else if (winner == 'O') {
          canvas.drawCircle(
            Offset(x + 26, y + 26),
            14,
            Paint()
              ..color = oColor
              ..strokeWidth = 4
              ..style = PaintingStyle.stroke,
          );
        }
      }
    }

    // Win line diagonal
    canvas.drawLine(
      const Offset(30, 30),
      const Offset(150, 150),
      Paint()
        ..color = AppTheme.amber.withValues(alpha: 0.6)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_MetaPainter old) => false;
}
