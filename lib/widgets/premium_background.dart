import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PremiumBackground extends StatelessWidget {
  final Widget child;

  const PremiumBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF210C35),
            AppColors.background2,
            AppColors.background,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _BackgroundPainter())),
          child,
        ],
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final baseWash = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x22111111), Color(0x00000000), Color(0x33000000)],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, baseWash);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.026)
      ..strokeWidth = 1;

    for (double x = -size.height; x < size.width; x += 52) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        linePaint,
      );
    }

    final topBand = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x55A855F7), Color(0x227C3AED), Color(0x00000000)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.42));

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.42),
      topBand,
    );

    final panelPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x1FE9D5FF), Color(0x087C3AED), Color(0x00000000)],
      ).createShader(Offset.zero & size);

    final panelPath = Path()
      ..moveTo(size.width * 0.56, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.58)
      ..lineTo(size.width * 0.76, size.height * 0.42)
      ..close();

    canvas.drawPath(panelPath, panelPaint);

    final railPaint = Paint()
      ..color = const Color(0x36E9D5FF)
      ..strokeWidth = 1.2;

    canvas.drawLine(
      Offset(size.width * 0.08, size.height * 0.12),
      Offset(size.width * 0.92, size.height * 0.12),
      railPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.88),
      Offset(size.width * 0.72, size.height * 0.88),
      railPaint..color = const Color(0x2A7C3AED),
    );

    final bottomBand = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.bottomRight,
            end: Alignment.topLeft,
            colors: [Color(0x337C3AED), Color(0x00000000)],
          ).createShader(
            Rect.fromLTWH(
              0,
              size.height * 0.48,
              size.width,
              size.height * 0.52,
            ),
          );

    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.48, size.width, size.height * 0.52),
      bottomBand,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
