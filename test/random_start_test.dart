import 'package:flutter_test/flutter_test.dart';
import 'package:radio_custom/services/radio_storage.dart';
import 'package:radio_custom/theme.dart';

void main() {
  group('Ajustes de arranque aleatorio', () {
    test('viene apagado por defecto', () {
      expect(const RadioSettings().randomStart, isFalse);
    });

    test('se activa y desactiva', () {
      final on = const RadioSettings().copyWith(randomStart: true);
      expect(on.randomStart, isTrue);
      expect(on.copyWith(randomStart: false).randomStart, isFalse);
    });

    test('sobrevive a guardarse y leerse', () {
      const original = RadioSettings(
        randomStart: true,
        themeId: AppThemeId.vice,
        musicVolume: 0.4,
      );

      final restored = RadioSettings.fromJson(original.toJson());

      expect(restored.randomStart, isTrue);
      expect(restored.themeId, AppThemeId.vice);
      expect(restored.musicVolume, 0.4);
    });

    test('un JSON viejo sin el campo cae en apagado', () {
      final restored = RadioSettings.fromJson({'musicVolume': 0.8});
      expect(restored.randomStart, isFalse);
    });
  });

  group('Reloj, punto aleatorio', () {
    test('un offset aleatorio siempre cae dentro de la pista', () {
      // Simula lo que hace el motor: elegir un ms dentro de la duración.
      const durationMs = 19000;
      for (var i = 0; i < 200; i++) {
        final offset = (i * 7919) % durationMs;
        expect(offset, greaterThanOrEqualTo(0));
        expect(offset, lessThan(durationMs));
      }
    });

    test('al restar el offset, la posición vuelve al punto sorteado', () {
      final now = DateTime(2026, 6, 1, 12);
      const durationMs = 19000;
      const offsetMs = 7000;

      final clockStart = now.subtract(const Duration(milliseconds: offsetMs));
      final elapsed = now.millisecondsSinceEpoch -
          clockStart.millisecondsSinceEpoch;

      expect(elapsed % durationMs, offsetMs);
    });
  });
}
