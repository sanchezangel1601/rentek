import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

class ExcavatorLoader extends StatefulWidget {
  final String message;

  const ExcavatorLoader({
    super.key,
    this.message = 'Iniciando sesión...',
  });

  @override
  State<ExcavatorLoader> createState() => _ExcavatorLoaderState();
}

class _ExcavatorLoaderState extends State<ExcavatorLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xF5ECEAE4),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: widget.message,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 280,
                height: 170,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => CustomPaint(
                    painter: _ExcavatorPainter(_controller.value),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.message,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ]),
          ),
        ),
      );
}

class _ExcavatorPainter extends CustomPainter {
  final double progress;
  const _ExcavatorPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 280;
    final sy = size.height / 170;
    canvas.save();
    canvas.scale(sx, sy);

    final line = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final lineOffset = progress * 30;
    for (var x = -30.0; x < 310; x += 22) {
      final start = x - lineOffset;
      canvas.drawLine(Offset(start, 155), Offset(start + 10, 155), line);
    }

    final dark = Paint()..color = const Color(0xFF28251F);
    final rubber = Paint()..color = const Color(0xFF3B3B3B);
    final yellow = Paint()..color = const Color(0xFFF6AD00);
    final highlight = Paint()
      ..color = const Color(0xFFFFD54F)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final stroke = Paint()
      ..color = const Color(0xFF8F5C00)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(133, 143), width: 210, height: 10),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 113, 195, 34),
        const Radius.circular(16),
      ),
      dark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(45, 119, 175, 21),
        const Radius.circular(10),
      ),
      rubber,
    );
    for (final x in [59.0, 94.0, 129.0, 164.0, 205.0]) {
      canvas.drawCircle(Offset(x, 130), x == 59 || x == 205 ? 9 : 5, dark);
      canvas.drawCircle(
        Offset(x, 130),
        x == 59 || x == 205 ? 4 : 2,
        Paint()..color = const Color(0xFF9A9A9A),
      );
    }

    final chassis = Path()
      ..moveTo(74, 112)
      ..lineTo(83, 91)
      ..lineTo(195, 91)
      ..lineTo(216, 112)
      ..close();
    canvas.drawPath(chassis, yellow);
    canvas.drawPath(chassis, stroke);

    final cabin = Path()
      ..moveTo(148, 92)
      ..lineTo(151, 59)
      ..quadraticBezierTo(153, 50, 163, 50)
      ..lineTo(190, 50)
      ..quadraticBezierTo(198, 50, 201, 60)
      ..lineTo(210, 92)
      ..close();
    canvas.drawPath(cabin, yellow);
    canvas.drawPath(cabin, stroke);
    final window = Path()
      ..moveTo(160, 57)
      ..lineTo(188, 57)
      ..lineTo(198, 84)
      ..lineTo(159, 84)
      ..close();
    canvas.drawPath(window, Paint()..color = const Color(0xFF365067));
    canvas.drawPath(window, Paint()..color = const Color(0xFF171D22)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawLine(const Offset(165, 61), const Offset(169, 80), Paint()..color = Colors.white24..strokeWidth = 3);

    final bob = math.sin(progress * math.pi * 2);
    final boomEnd = Offset(99 + 7 * bob, -31 + 8 * bob);
    canvas.save();
    canvas.translate(109, 81);
    canvas.drawLine(Offset.zero, boomEnd, Paint()..color = const Color(0xFF8F5C00)..strokeWidth = 23..strokeCap = StrokeCap.round);
    canvas.drawLine(Offset.zero, boomEnd, Paint()..color = const Color(0xFFF6AD00)..strokeWidth = 17..strokeCap = StrokeCap.round);
    canvas.drawLine(const Offset(12, -6), Offset(boomEnd.dx - 8, boomEnd.dy + 2), highlight);

    final stickEnd = Offset(boomEnd.dx + 26, boomEnd.dy + 57);
    canvas.drawLine(boomEnd, stickEnd, Paint()..color = const Color(0xFF8F5C00)..strokeWidth = 15..strokeCap = StrokeCap.round);
    canvas.drawLine(boomEnd, stickEnd, Paint()..color = const Color(0xFFF6AD00)..strokeWidth = 10..strokeCap = StrokeCap.round);
    canvas.drawLine(const Offset(24, 4), Offset(boomEnd.dx + 17, boomEnd.dy + 31), Paint()..color = const Color(0xFF777777)..strokeWidth = 5..strokeCap = StrokeCap.round);
    canvas.drawCircle(boomEnd, 5, dark);
    canvas.drawCircle(stickEnd, 4, dark);

    final bucket = Path()
      ..moveTo(stickEnd.dx - 5, stickEnd.dy - 3)
      ..quadraticBezierTo(stickEnd.dx + 22, stickEnd.dy - 11, stickEnd.dx + 31, stickEnd.dy + 6)
      ..lineTo(stickEnd.dx + 27, stickEnd.dy + 22)
      ..lineTo(stickEnd.dx + 13, stickEnd.dy + 17)
      ..close();
    canvas.drawPath(bucket, Paint()..color = const Color(0xFF805234));
    canvas.drawPath(bucket, Paint()..color = const Color(0xFF3D291C)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExcavatorPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
