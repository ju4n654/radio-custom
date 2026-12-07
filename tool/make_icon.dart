import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Genera los recursos de ícono de Android:
///
/// * `ic_launcher.png` en cada densidad (ícono clásico).
/// * `ic_launcher_foreground.png` para el ícono adaptativo (Android 8+), que
///   necesita el dibujo con margen interno porque el sistema recorta la forma.
/// * `ic_stat_radio.png` monocromo para la notificación de reproducción.
void main(List<String> args) {
  final resDir = args.isNotEmpty ? args[0] : 'android/app/src/main/res';

  // Densidades y lado del ícono clásico.
  const sizes = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  // El adaptativo usa 108 dp: con el dibujo al 66% queda dentro del círculo.
  const adaptiveSizes = <String, int>{
    'mipmap-mdpi': 108,
    'mipmap-hdpi': 162,
    'mipmap-xhdpi': 216,
    'mipmap-xxhdpi': 324,
    'mipmap-xxxhdpi': 432,
  };

  const notifSizes = <String, int>{
    'drawable-mdpi': 24,
    'drawable-hdpi': 36,
    'drawable-xhdpi': 48,
    'drawable-xxhdpi': 72,
    'drawable-xxxhdpi': 96,
  };

  for (final entry in sizes.entries) {
    final size = entry.value;
    final big = _drawFull(size * 4);
    final small = img.copyResize(
      big,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
    final dir = Directory('$resDir/${entry.key}');
    dir.createSync(recursive: true);
    File('${dir.path}/ic_launcher.png')
        .writeAsBytesSync(img.encodePng(small, level: 9));
    stdout.writeln('${entry.key}/ic_launcher.png  ($size)');
  }

  for (final entry in adaptiveSizes.entries) {
    final size = entry.value;
    // Fondo: degradado del tema oscuro, a sangre (el sistema lo recorta).
    final bg = _drawAdaptiveBackground(size * 2);
    // Frente: la radio con margen interno.
    final fg = _drawAdaptiveForeground(size * 2);
    final dir = Directory('$resDir/${entry.key}');
    dir.createSync(recursive: true);
    File('${dir.path}/ic_launcher_background.png').writeAsBytesSync(
      img.encodePng(
        img.copyResize(bg, width: size, height: size,
            interpolation: img.Interpolation.average),
        level: 9,
      ),
    );
    File('${dir.path}/ic_launcher_foreground.png').writeAsBytesSync(
      img.encodePng(
        img.copyResize(fg, width: size, height: size,
            interpolation: img.Interpolation.average),
        level: 9,
      ),
    );
    stdout.writeln('${entry.key}/ic_launcher_(background|foreground).png');
  }

  for (final entry in notifSizes.entries) {
    final size = entry.value;
    final icon = _drawNotifIcon(size * 4);
    final dir = Directory('$resDir/${entry.key}');
    dir.createSync(recursive: true);
    File('${dir.path}/ic_stat_radio.png').writeAsBytesSync(
      img.encodePng(
        img.copyResize(icon, width: size, height: size,
            interpolation: img.Interpolation.average),
        level: 9,
      ),
    );
    stdout.writeln('${entry.key}/ic_stat_radio.png');
  }

  // Preview grande para revisar a ojo.
  File('icon_1024.png')
      .writeAsBytesSync(img.encodePng(_drawFull(1024), level: 9));
  stdout.writeln('icon_1024.png');
}

// ----------------------------------------------------------------------

/// Ícono completo (para el launcher clásico).
img.Image _drawFull(int s) {
  final canvas = img.Image(width: s, height: s, numChannels: 4);
  final p = _Painter(canvas);
  _paintBackground(p, s, scale: 1);
  _paintRadio(p, s, scale: 1, offsetY: 0);
  return canvas;
}

/// Fondo del adaptativo: sólo el degradado, sin margen.
img.Image _drawAdaptiveBackground(int s) {
  final canvas = img.Image(width: s, height: s, numChannels: 4);
  _paintBackground(_Painter(canvas), s, scale: 1);
  return canvas;
}

/// Frente del adaptativo: la radio al 62% centrada, sobre transparente.
img.Image _drawAdaptiveForeground(int s) {
  final canvas = img.Image(width: s, height: s, numChannels: 4);
  final p = _Painter(canvas);
  // El recorte del sistema llega a ~66%; dibujamos al 58% para no cortar nada.
  _paintRadio(p, s, scale: 0.58, offsetY: s * 0.02);
  return canvas;
}

/// Ícono de notificación: silueta blanca de una radio (Android la tiñe).
img.Image _drawNotifIcon(int s) {
  final canvas = img.Image(width: s, height: s, numChannels: 4);
  final p = _Painter(canvas);
  const color = 0xFFFFFFFF;

  // Cuerpo de la radio, con más altura para que se lea en 24 px.
  final x = s * 0.06;
  final y = s * 0.34;
  final w = s * 0.88;
  final h = s * 0.52;

  p.roundRect(x, y, w, h, s * 0.10, color);

  // Dial (agujero) a la izquierda.
  p.clearCircle(x + w * 0.25, y + h * 0.36, w * 0.155);

  // Rejilla del altavoz: tres ranuras horizontales.
  for (var i = 0; i < 3; i++) {
    p.clearRect(
      x + w * 0.55,
      y + h * 0.22 + i * (h * 0.17),
      w * 0.34,
      h * 0.09,
    );
  }

  // Perilla inferior izquierda.
  p.clearCircle(x + w * 0.25, y + h * 0.75, w * 0.10);

  // Antena, dentro del lienzo.
  p.line(x + w * 0.80, y, x + w * 0.92, y - h * 0.48, s * 0.07, color);

  return canvas;
}

// ----------------------------------------------------------------------

void _paintBackground(_Painter p, int s, {required double scale}) {
  const top = 0xFF1B2230;
  const bottom = 0xFF0C1017;
  for (var y = 0; y < s; y++) {
    final t = y / (s - 1);
    p.fillRect(0, y, s, 1, _lerpColor(top, bottom, t));
  }
  p.radialGlow(
    centerX: s * 0.5,
    centerY: s * 0.52,
    radius: s * 0.46,
    color: 0xFFFFB74D,
    alpha: 0.20,
  );
}

void _paintRadio(
  _Painter p,
  int s, {
  required double scale,
  required double offsetY,
}) {
  // Todas las medidas parten de `unit`, que se achica en el adaptativo.
  final unit = s * scale;
  final originX = (s - unit) / 2;
  final originY = (s - unit) / 2 + offsetY;

  double ux(double v) => originX + unit * v;
  double uy(double v) => originY + unit * v;
  double us(double v) => unit * v;

  final bodyX = ux(0.14);
  final bodyY = uy(0.34);
  final bodyW = us(0.72);
  final bodyH = us(0.44);
  final radius = us(0.075);

  // Sombra.
  p.roundRect(bodyX + us(0.012), bodyY + us(0.018), bodyW, bodyH, radius,
      0x55000000);

  // Cuerpo con degradado ámbar.
  p.gradientRoundRect(
    bodyX,
    bodyY,
    bodyW,
    bodyH,
    radius,
    topColor: 0xFFFFC96B,
    bottomColor: 0xFFE8892B,
  );

  // Bisel superior.
  p.roundRect(bodyX, bodyY, bodyW, bodyH * 0.5, radius, 0x33FFFFFF);

  // Altavoz.
  final gx = bodyX + bodyW * 0.52;
  final gy = bodyY + bodyH * 0.14;
  final gw = bodyW * 0.40;
  final gh = bodyH * 0.40;
  p.roundRect(gx, gy, gw, gh, us(0.018), 0xFF3B2A12);
  final slotH = gh / 9;
  for (var i = 0; i < 4; i++) {
    p.roundRect(
      gx + gw * 0.12,
      gy + slotH * (1 + i * 2),
      gw * 0.76,
      slotH,
      slotH / 2,
      0xFF20160A,
    );
  }

  // Dial.
  final dcx = bodyX + bodyW * 0.24;
  final dcy = bodyY + bodyH * 0.36;
  final dr = bodyW * 0.15;
  p.circle(dcx, dcy, dr, 0xFF3B2A12);
  p.circle(dcx, dcy, dr * 0.82, 0xFFFFF3DC);
  p.line(
    dcx,
    dcy,
    dcx + dr * 0.50 * math.cos(-0.6),
    dcy + dr * 0.50 * math.sin(-0.6),
    us(0.012),
    0xFFE8892B,
  );
  p.circle(dcx, dcy, dr * 0.14, 0xFFE8892B);

  // Parlante.
  final scx = bodyX + bodyW * 0.235;
  final scy = bodyY + bodyH * 0.78;
  final sr = bodyW * 0.105;
  p.circle(scx, scy, sr, 0xFF3B2A12);
  p.circle(scx, scy, sr * 0.72, 0xFF6B5330);
  p.circle(scx, scy, sr * 0.30, 0xFF3B2A12);

  // Perilla.
  final kcx = bodyX + bodyW * 0.66;
  final kcy = bodyY + bodyH * 0.78;
  final kr = bodyW * 0.075;
  p.circle(kcx, kcy, kr, 0xFF3B2A12);
  p.circle(kcx, kcy, kr * 0.80, 0xFFFFD79A);
  p.line(
    kcx,
    kcy - kr * 0.62,
    kcx,
    kcy - kr * 0.20,
    us(0.010),
    0xFF8A5A1E,
  );

  // Antena (dentro del margen seguro).
  p.line(
    bodyX + bodyW * 0.84,
    bodyY,
    bodyX + bodyW * 0.98,
    bodyY - bodyH * 0.46,
    us(0.030),
    0xFF8A5A1E,
  );
  p.circle(
    bodyX + bodyW * 0.98,
    bodyY - bodyH * 0.46,
    us(0.024),
    0xFFFFD79A,
  );
}

// ---------------------------------------------------------------- primitivas

class _Painter {
  _Painter(this.image);

  final img.Image image;

  void blend(int x, int y, int color, double alpha) {
    if (x < 0 || y < 0 || x >= image.width || y >= image.height) return;
    final dr = (color >> 16) & 0xFF;
    final dg = (color >> 8) & 0xFF;
    final db = color & 0xFF;
    final da = (color >> 24) & 0xFF;
    final a = (alpha * (da / 255)).clamp(0.0, 1.0);
    if (a <= 0) return;

    final px = image.getPixel(x, y);
    // El lienzo arranca transparente: hay que componer sobre su alfa real.
    final dstA = px.a / 255.0;
    final outA = a + dstA * (1 - a);
    if (outA <= 0) return;

    final r = ((dr * a + px.r * dstA * (1 - a)) / outA).round().clamp(0, 255);
    final g = ((dg * a + px.g * dstA * (1 - a)) / outA).round().clamp(0, 255);
    final b = ((db * a + px.b * dstA * (1 - a)) / outA).round().clamp(0, 255);
    image.setPixelRgba(x, y, r, g, b, (outA * 255).round().clamp(0, 255));
  }

  void fillRect(int x, int y, int w, int h, int color) {
    for (var yy = y; yy < y + h; yy++) {
      for (var xx = x; xx < x + w; xx++) {
        blend(xx, yy, color, 1);
      }
    }
  }

  void roundRect(
    double x,
    double y,
    double w,
    double h,
    double r,
    int color, {
    double alpha = 1,
  }) {
    for (var yy = y.floor(); yy < (y + h).ceil(); yy++) {
      for (var xx = x.floor(); xx < (x + w).ceil(); xx++) {
        final cov = _roundRectCoverage(xx + 0.5, yy + 0.5, x, y, w, h, r);
        if (cov > 0) blend(xx, yy, color, cov * alpha);
      }
    }
  }

  void gradientRoundRect(
    double x,
    double y,
    double w,
    double h,
    double r, {
    required int topColor,
    required int bottomColor,
  }) {
    for (var yy = y.floor(); yy < (y + h).ceil(); yy++) {
      for (var xx = x.floor(); xx < (x + w).ceil(); xx++) {
        final cov = _roundRectCoverage(xx + 0.5, yy + 0.5, x, y, w, h, r);
        if (cov <= 0) continue;
        final t = ((yy - y) / h).clamp(0.0, 1.0);
        blend(xx, yy, _lerpColor(topColor, bottomColor, t), cov);
      }
    }
  }

  void circle(double cx, double cy, double radius, int color,
      {double alpha = 1}) {
    for (var yy = (cy - radius).floor(); yy <= (cy + radius).ceil(); yy++) {
      for (var xx = (cx - radius).floor(); xx <= (cx + radius).ceil(); xx++) {
        final dx = xx + 0.5 - cx;
        final dy = yy + 0.5 - cy;
        final dist = math.sqrt(dx * dx + dy * dy);
        final cov = (radius - dist + 0.5).clamp(0.0, 1.0);
        if (cov > 0) blend(xx, yy, color, cov * alpha);
      }
    }
  }

  /// Borra (hace transparente) un rectángulo, para recortar siluetas.
  void clearRect(double x, double y, double w, double h) {
    for (var yy = y.floor(); yy < (y + h).ceil(); yy++) {
      for (var xx = x.floor(); xx < (x + w).ceil(); xx++) {
        if (xx < 0 || yy < 0 || xx >= image.width || yy >= image.height) {
          continue;
        }
        // Cobertura suave en los bordes redondeados del recorte.
        final cov = _roundRectCoverage(xx + 0.5, yy + 0.5, x, y, w, h, h / 2);
        if (cov <= 0) continue;
        final px = image.getPixel(xx, yy);
        final a = (px.a * (1 - cov)).round().clamp(0, 255);
        image.setPixelRgba(xx, yy, px.r, px.g, px.b, a);
      }
    }
  }

  /// Borra (hace transparente) un círculo, para recortar siluetas.
  void clearCircle(double cx, double cy, double radius) {
    for (var yy = (cy - radius).floor(); yy <= (cy + radius).ceil(); yy++) {
      for (var xx = (cx - radius).floor(); xx <= (cx + radius).ceil(); xx++) {
        if (xx < 0 || yy < 0 || xx >= image.width || yy >= image.height) {
          continue;
        }
        final dx = xx + 0.5 - cx;
        final dy = yy + 0.5 - cy;
        final dist = math.sqrt(dx * dx + dy * dy);
        final cov = (radius - dist + 0.5).clamp(0.0, 1.0);
        if (cov <= 0) continue;
        final px = image.getPixel(xx, yy);
        final a = (px.a * (1 - cov)).round().clamp(0, 255);
        image.setPixelRgba(xx, yy, px.r, px.g, px.b, a);
      }
    }
  }

  void line(
    double x1,
    double y1,
    double x2,
    double y2,
    double width,
    int color,
  ) {
    final length = math.sqrt(math.pow(x2 - x1, 2) + math.pow(y2 - y1, 2));
    final steps = (length * 2).ceil();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      circle(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, width / 2, color);
    }
  }

  void radialGlow({
    required double centerX,
    required double centerY,
    required double radius,
    required int color,
    required double alpha,
  }) {
    for (var yy = (centerY - radius).floor();
        yy <= (centerY + radius).ceil();
        yy++) {
      for (var xx = (centerX - radius).floor();
          xx <= (centerX + radius).ceil();
          xx++) {
        final dx = xx + 0.5 - centerX;
        final dy = yy + 0.5 - centerY;
        final dist = math.sqrt(dx * dx + dy * dy) / radius;
        if (dist > 1) continue;
        final falloff = math.pow(1 - dist, 2).toDouble();
        blend(xx, yy, color, alpha * falloff);
      }
    }
  }

  double _roundRectCoverage(
    double px,
    double py,
    double x,
    double y,
    double w,
    double h,
    double r,
  ) {
    final left = x + r;
    final right = x + w - r;
    final top = y + r;
    final bottom = y + h - r;

    if (px >= left && px <= right) {
      if (py >= y && py <= y + h) return 1;
      return 0;
    }
    if (py >= top && py <= bottom) {
      if (px >= x && px <= x + w) return 1;
      return 0;
    }

    final cx = px < left ? left : right;
    final cy = py < top ? top : bottom;
    final dx = px - cx;
    final dy = py - cy;
    final dist = math.sqrt(dx * dx + dy * dy);
    return (r - dist + 0.5).clamp(0.0, 1.0);
  }
}

int _lerpColor(int a, int b, double t) {
  final ar = (a >> 16) & 0xFF, ag = (a >> 8) & 0xFF, ab = a & 0xFF;
  final br = (b >> 16) & 0xFF, bg = (b >> 8) & 0xFF, bb = b & 0xFF;
  final r = (ar + (br - ar) * t).round();
  final g = (ag + (bg - ag) * t).round();
  final bl = (ab + (bb - ab) * t).round();
  return 0xFF000000 | (r << 16) | (g << 8) | bl;
}
