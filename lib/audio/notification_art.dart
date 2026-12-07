import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/media_art.dart';
import '../theme.dart';
import '../widgets/media_art_thumb.dart';

/// Genera la carátula que Android muestra en la notificación y en la pantalla
/// de bloqueo.
///
/// `audio_service` no permite cambiar el color de la notificación, pero sí la
/// imagen grande. Por eso dibujamos una portada con la **paleta del tema
/// activo** y el ícono de la pista, así el "modo secundario" (notificación y
/// bloqueo) se siente parte de la misma app.
class NotificationArt {
  NotificationArt._();

  static const int _size = 512;

  /// Devuelve la ruta de una imagen lista para usar, o `null` si no se pudo
  /// generar.
  ///
  /// [cacheKey] identifica la combinación de tema + ícono, así no se vuelve a
  /// dibujar la misma portada dos veces.
  static Future<String?> build({
    required Directory cacheDir,
    required String cacheKey,
    required AppColors colors,
    required MediaArt art,
  }) async {
    try {
      final safeKey = cacheKey.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
      final file = File(
        '${cacheDir.path}${Platform.pathSeparator}cover_$safeKey.png',
      );
      if (await file.exists() && await file.length() > 0) {
        return file.path;
      }

      await cacheDir.create(recursive: true);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = 512.0;
      const rect = Rect.fromLTWH(0, 0, size, size);

      // Fondo: el degradado de acento del tema, o su color de acento suave.
      final backgroundPaint = Paint();
      final gradient = colors.accentGradient;
      if (gradient != null) {
        backgroundPaint.shader = gradient.createShader(rect);
      } else {
        backgroundPaint.color = colors.accentSoft;
      }
      canvas.drawRect(rect, backgroundPaint);

      // Halo suave para que el ícono respire.
      canvas.drawCircle(
        const Offset(size / 2, size / 2),
        size * 0.3,
        Paint()..color = colors.surface.withValues(alpha: 0.45),
      );

      // Ícono de la pista centrado.
      _paintIcon(canvas, art, size, colors.accentDeep);

      final picture = recorder.endRecording();
      final image = await picture.toImage(_size, _size);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      if (bytes == null) return null;

      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      return file.path;
    } catch (_) {
      // Si falla el dibujo, la notificación cae al ícono de la app.
      return null;
    }
  }

  /// Dibuja el glifo del ícono de Material usando su fuente.
  static void _paintIcon(
    Canvas canvas,
    MediaArt art,
    double size,
    Color color,
  ) {
    final icon = artIcon(art);
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size * 0.34,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(
        (size - painter.width) / 2,
        (size - painter.height) / 2,
      ),
    );
  }

  /// Borra las portadas generadas (por ejemplo al cambiar de tema).
  static Future<void> clearCache(Directory cacheDir) async {
    try {
      if (!await cacheDir.exists()) return;
      await for (final entity in cacheDir.list()) {
        if (entity is File && entity.path.contains('cover_')) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Sin importancia.
    }
  }
}
