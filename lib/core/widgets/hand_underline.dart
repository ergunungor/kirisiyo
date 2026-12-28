import 'package:flutter/material.dart';
import '../../app/app_colors.dart';

/// Kırışıyo'nun imza detayı: kelimenin altında el çizimi tek çizgi.
///
/// Giriş ekranlarında yalnızca bir kelimeye uygulanır.
class HandUnderlined extends StatelessWidget {
  const HandUnderlined({
    super.key,
    required this.text,
    required this.style,
    this.color = AppColors.primary,
    this.strokeWidth = 2.6,
  });

  final String text;
  final TextStyle style;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Text(text, style: style),
        Positioned(
          left: 0,
          right: 0,
          bottom: -9,
          height: 10,
          child: CustomPaint(
            painter: _UnderlinePainter(color: color, strokeWidth: strokeWidth),
          ),
        ),
      ],
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  _UnderlinePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.01, h * 0.62)
      ..cubicTo(w * 0.17, h * 0.12, w * 0.34, h * 0.95, w * 0.53, h * 0.52)
      ..cubicTo(w * 0.68, h * 0.2, w * 0.86, h * 0.3, w * 0.99, h * 0.55);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _UnderlinePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}
