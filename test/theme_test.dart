import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radio_custom/theme.dart';

void main() {
  group('Temas', () {
    test('cada tema expone su paleta', () {
      expect(AppColors.forId(AppThemeId.dark).background, AppColors.dark.background);
      expect(AppColors.forId(AppThemeId.light).background, AppColors.light.background);
      expect(AppColors.forId(AppThemeId.vice).background, AppColors.vice.background);
      expect(AppColors.forId(AppThemeId.lcdBlue).background, AppColors.lcdBlue.background);
      expect(AppColors.forId(AppThemeId.lcdGreen).background, AppColors.lcdGreen.background);
      expect(AppColors.forId(AppThemeId.rose).background, AppColors.rose.background);
    });

    test('todos los temas tienen contraste entre texto y fondo', () {
      for (final id in AppThemeId.values) {
        final c = AppColors.forId(id);
        // La diferencia de luminancia debe ser notoria para poder leer.
        final diff =
            (c.title.computeLuminance() - c.background.computeLuminance()).abs();
        expect(diff, greaterThan(0.3), reason: 'Tema ${id.name}');
      }
    });

    test('el fondo es un color plano y opaco en todos los temas', () {
      // Ningún tema usa degradado de fondo: se pinta un solo color.
      for (final id in AppThemeId.values) {
        final c = AppColors.forId(id);
        expect(c.background.a, 1.0, reason: 'Tema ${id.name}');
      }
    });

    test('el tema claro es realmente claro y el oscuro realmente oscuro', () {
      expect(AppColors.light.background.computeLuminance(), greaterThan(0.7));
      expect(AppColors.dark.background.computeLuminance(), lessThan(0.1));
      expect(AppColors.vice.background.computeLuminance(), lessThan(0.1));
    });

    test('solo el 80s tiene degradado de acento en los botones', () {
      expect(AppColors.vice.accentGradient, isNotNull);
      expect(AppColors.dark.accentGradient, isNull);
      expect(AppColors.light.accentGradient, isNull);
      expect(AppColors.lcdBlue.accentGradient, isNull);
      expect(AppColors.lcdGreen.accentGradient, isNull);
      expect(AppColors.rose.accentGradient, isNull);
    });

    test('solo los temas LCD llevan textura de pantalla', () {
      expect(AppColors.lcdBlue.scanlineColor, isNotNull);
      expect(AppColors.lcdGreen.scanlineColor, isNotNull);
      expect(AppColors.dark.scanlineColor, isNull);
      expect(AppColors.light.scanlineColor, isNull);
      expect(AppColors.vice.scanlineColor, isNull);
      expect(AppColors.rose.scanlineColor, isNull);
    });

    test('solo el tema rosa lleva decorado de flores y corazones', () {
      expect(AppColors.rose.patternColor, isNotNull);
      expect(AppColors.dark.patternColor, isNull);
      expect(AppColors.light.patternColor, isNull);
      expect(AppColors.vice.patternColor, isNull);
      expect(AppColors.lcdBlue.patternColor, isNull);
      expect(AppColors.lcdGreen.patternColor, isNull);
    });

    test('solo el 80s tiene el celeste de contraste', () {
      expect(AppColors.vice.contrastColor, isNotNull);
      expect(AppColors.dark.contrastColor, isNull);
      expect(AppColors.rose.contrastColor, isNull);
    });

    test('el LCD azul es retroiluminado: fondo oscuro y acento claro', () {
      expect(AppColors.lcdBlue.background.computeLuminance(), lessThan(0.15));
      expect(AppColors.lcdBlue.accent.computeLuminance(), greaterThan(0.4));
    });

    test('el LCD verde es reflectivo: fondo claro con texto oscuro', () {
      // Como la pantalla del C115 a la luz del día: verde salvia claro y
      // píxeles oscuros.
      final c = AppColors.lcdGreen;
      expect(c.background.computeLuminance(), greaterThan(0.35));
      expect(c.title.computeLuminance(), lessThan(0.1));
      expect(
        c.accent.computeLuminance(),
        lessThan(c.background.computeLuminance()),
      );
    });

    test('el tema rosa es claro y con buen contraste', () {
      final c = AppColors.rose;
      expect(c.background.computeLuminance(), greaterThan(0.75));
      expect(c.title.computeLuminance(), lessThan(0.2));
    });

    test('el ThemeData trae la paleta en sus extensions', () {
      for (final id in AppThemeId.values) {
        final theme = buildAppTheme(id);
        expect(theme.extension<AppColors>(), AppColors.forId(id));
      }
    });

    test('el id sobrevive a guardarse y leerse', () {
      for (final id in AppThemeId.values) {
        expect(AppThemeId.fromName(id.name), id);
      }
      // Valor desconocido o nulo cae en el tema oscuro.
      expect(AppThemeId.fromName('no-existe'), AppThemeId.dark);
      expect(AppThemeId.fromName(null), AppThemeId.dark);
    });

    test('los temas claros usan barra de estado e iconos oscuros', () {
      for (final id in [
        AppThemeId.light,
        AppThemeId.lcdGreen,
        AppThemeId.rose,
      ]) {
        final theme = buildAppTheme(id);
        expect(theme.colorScheme.brightness, Brightness.light);
        expect(
          theme.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
          Brightness.dark,
          reason: 'Tema ${id.name}',
        );
      }
    });

    test('las barras del sistema son transparentes (edge-to-edge)', () {
      // Si la barra de navegación pinta un color, corta el fondo y se ve una
      // costura horizontal en algunos teléfonos.
      final style =
          buildAppTheme(AppThemeId.vice).appBarTheme.systemOverlayStyle!;
      expect(style.statusBarColor, Colors.transparent);
      expect(style.systemNavigationBarColor, Colors.transparent);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
    });

    testWidgets('AppColors.of devuelve la paleta del tema activo', (
      tester,
    ) async {
      late AppColors seen;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(AppThemeId.vice),
          home: Builder(
            builder: (context) {
              seen = AppColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(seen.background, AppColors.vice.background);
      expect(seen.accent, AppColors.vice.accent);
    });
  });
}
