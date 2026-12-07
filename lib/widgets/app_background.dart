import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Fondo de la app: un color plano del tema.
///
/// Encima del color, según el tema, dibuja:
/// * líneas horizontales (temas LCD del Motorola C115),
/// * flores y corazones tenues (tema rosa pastel).
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    // `Stack` + `Positioned.fill` garantiza que el fondo cubra siempre toda la
    // pantalla, sin importar el alto del contenido.
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: ColoredBox(color: colors.background),
        ),
        if (colors.patternColor != null || colors.scanlineColor != null)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _DecorPainter(
                  scanline: colors.scanlineColor,
                  pattern: colors.patternColor,
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

class _DecorPainter extends CustomPainter {
  _DecorPainter({required this.scanline, required this.pattern});

  final Color? scanline;
  final Color? pattern;

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern != null) {
      _FlowerHeartPainter.paintOn(canvas, size, pattern!);
    }
    if (scanline != null) {
      _paintScanlines(canvas, size, scanline!);
    }
  }

  void _paintScanlines(Canvas canvas, Size size, Color paintColor) {
    final paint = Paint()
      ..color = paintColor
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DecorPainter old) =>
      old.scanline != scanline || old.pattern != pattern;
}

/// Dibuja flores de cinco pétalos y corazones repartidos por el fondo.
///
/// La posición es pseudoaleatoria pero **determinista**: si se usara
/// `Random()` sin semilla, el decorado saltaría en cada repintado.
class _FlowerHeartPainter {
  static void paintOn(Canvas canvas, Size size, Color color) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fill = Paint()
      ..color = color.withValues(alpha: color.a * 0.55)
      ..style = PaintingStyle.fill;

    const cell = 118.0;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / cell).ceil() + 1;
    final rnd = math.Random(20240607);

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final jitterX = (rnd.nextDouble() - 0.5) * 26;
        final jitterY = (rnd.nextDouble() - 0.5) * 26;
        final jitterScale = 0.8 + rnd.nextDouble() * 0.5;
        final angle = (rnd.nextDouble() - 0.5) * 0.5;

        final center = Offset(
          col * cell + cell / 2 + jitterX,
          row * cell + cell / 2 + jitterY,
        );

        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        canvas.scale(jitterScale);

        if (rnd.nextBool()) {
          _drawHeart(canvas, stroke, fill);
        } else {
          _drawFlower(canvas, stroke);
        }
        canvas.restore();
      }
    }
  }

  static void _drawFlower(Canvas canvas, Paint stroke) {
    const petals = 5;
    const petalDistance = 10.0;
    const petalRadius = 8.0;

    for (var i = 0; i < petals; i++) {
      final a = (2 * math.pi / petals) * i - math.pi / 2;
      final p = Offset(math.cos(a) * petalDistance, math.sin(a) * petalDistance);
      canvas.drawCircle(p, petalRadius, stroke);
    }
    canvas.drawCircle(Offset.zero, 2.6, stroke);
  }

  static void _drawHeart(Canvas canvas, Paint stroke, Paint fill) {
    const s = 13.0;
    final path = Path()
      ..moveTo(0, s * 0.75)
      ..cubicTo(-s * 1.15, -s * 0.1, -s * 0.62, -s * 0.95, 0, -s * 0.32)
      ..cubicTo(s * 0.62, -s * 0.95, s * 1.15, -s * 0.1, 0, s * 0.75)
      ..close();

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }
}
