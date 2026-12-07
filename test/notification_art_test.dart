import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:radio_custom/audio/notification_art.dart';
import 'package:radio_custom/models/media_art.dart';
import 'package:radio_custom/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Carátula de la notificación', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('notif_art_test');
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    test('genera un PNG para cada tema', () async {
      for (final id in AppThemeId.values) {
        final path = await NotificationArt.build(
          cacheDir: tempDir,
          cacheKey: 'test_${id.name}',
          colors: AppColors.forId(id),
          art: MediaArt.music,
        );

        expect(path, isNotNull, reason: 'Tema ${id.name}');
        final file = File(path!);
        expect(await file.exists(), isTrue);
        expect(await file.length(), greaterThan(1000));
      }
    });

    test('reutiliza la imagen ya generada', () async {
      final first = await NotificationArt.build(
        cacheDir: tempDir,
        cacheKey: 'misma_clave',
        colors: AppColors.rose,
        art: MediaArt.music,
      );
      final second = await NotificationArt.build(
        cacheDir: tempDir,
        cacheKey: 'misma_clave',
        colors: AppColors.rose,
        art: MediaArt.music,
      );

      expect(first, second);
      expect(first, isNotNull);
    });

    test('temas distintos producen archivos distintos', () async {
      final rose = await NotificationArt.build(
        cacheDir: tempDir,
        cacheKey: 'rosa',
        colors: AppColors.rose,
        art: MediaArt.music,
      );
      final green = await NotificationArt.build(
        cacheDir: tempDir,
        cacheKey: 'verde',
        colors: AppColors.lcdGreen,
        art: MediaArt.music,
      );

      expect(rose, isNot(green));
    });

    test('limpia el caché de portadas', () async {
      await NotificationArt.build(
        cacheDir: tempDir,
        cacheKey: 'borrar',
        colors: AppColors.dark,
        art: MediaArt.music,
      );
      expect((await tempDir.list().toList()), isNotEmpty);

      await NotificationArt.clearCache(tempDir);
      expect(await tempDir.list().toList(), isEmpty);
    });
  });
}
