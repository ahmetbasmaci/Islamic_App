import 'package:flutter/material.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../data/models/marked_page.dart';

/// Displays a sleek colored bookmark ribbon matching the page's
/// [BookmarkCategory] (replacing Flutter's generic red debug banner).
class QuranBanner extends StatelessWidget {
  const QuranBanner({
    super.key,
    required this.isMarked,
    required this.child,
    this.category = BookmarkCategory.general,
  });

  final bool isMarked;
  final BookmarkCategory category;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isMarked) return child;
    final ribbonColor = category.color(isDark: context.isDark);
    return Stack(
      children: [
        child,
        PositionedDirectional(
          top: 0,
          start: 18,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size(20, 32),
              painter: _BookmarkRibbonPainter(color: ribbonColor),
            ),
          ),
        ),
      ],
    );
  }
}

class _BookmarkRibbonPainter extends CustomPainter {
  const _BookmarkRibbonPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 8)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 3, false);
    canvas.drawPath(path, Paint()..color = color);
    final innerLine = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawLine(
      const Offset(3, 0),
      Offset(3, size.height - 4),
      innerLine,
    );
    canvas.drawLine(
      Offset(size.width - 3, 0),
      Offset(size.width - 3, size.height - 4),
      innerLine,
    );
  }

  @override
  bool shouldRepaint(covariant _BookmarkRibbonPainter oldDelegate) =>
      oldDelegate.color != color;
}
