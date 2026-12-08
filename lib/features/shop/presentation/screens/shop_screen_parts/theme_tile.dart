part of '../shop_screen.dart';

class _ThemeTile extends StatelessWidget {
  final BoardThemeDefinition theme;
  final bool equipped;
  final VoidCallback onTap;

  const _ThemeTile({required this.theme, required this.equipped, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: equipped ? theme.x : Colors.white.withValues(alpha: 0.06), width: equipped ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              child: Container(
                color: theme.preview,
                child: Center(
                  child: CustomPaint(
                    size: const Size(60, 60),
                    painter: _ThemePreviewPainter(xColor: theme.x, oColor: theme.o),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s12, AppSpacing.s8, AppSpacing.s12, AppSpacing.s10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      theme.name(context.l10n),
                      style: GoogleFonts.spaceGrotesk(
                        fontWeight: FontWeight.w600,
                        fontSize: AppTypography.label,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  if (equipped)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s3),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        context.l10n.equipped,
                        style: GoogleFonts.spaceGrotesk(fontSize: AppTypography.caption, color: AppTheme.success),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemePreviewPainter extends CustomPainter {
  final Color xColor;
  final Color oColor;

  const _ThemePreviewPainter({required this.xColor, required this.oColor});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(size.width / 3, 0), Offset(size.width / 3, size.height), gridPaint);
    canvas.drawLine(Offset(size.width * 2 / 3, 0), Offset(size.width * 2 / 3, size.height), gridPaint);
    canvas.drawLine(Offset(0, size.height / 3), Offset(size.width, size.height / 3), gridPaint);
    canvas.drawLine(Offset(0, size.height * 2 / 3), Offset(size.width, size.height * 2 / 3), gridPaint);

    final xPaint = Paint()
      ..color = xColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(6, 6), const Offset(14, 14), xPaint);
    canvas.drawLine(const Offset(14, 6), const Offset(6, 14), xPaint);

    canvas.drawCircle(
      Offset(size.width - 10, 10),
      5,
      Paint()
        ..color = oColor
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ThemePreviewPainter old) => old.xColor != xColor || old.oColor != oColor;
}
