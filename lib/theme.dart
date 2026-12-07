import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Temas disponibles en la app.
enum AppThemeId {
  dark('Oscuro', Icons.dark_mode_outlined),
  light('Claro', Icons.light_mode_outlined),
  vice('Vice 80s', Icons.local_florist_outlined),
  lcdBlue('LCD azul', Icons.phonelink_ring_outlined),
  lcdGreen('LCD verde', Icons.smartphone_outlined),
  rose('Rosa pastel', Icons.favorite_outline_rounded);

  const AppThemeId(this.label, this.icon);

  final String label;
  final IconData icon;

  static AppThemeId fromName(Object? value) {
    return AppThemeId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemeId.dark,
    );
  }
}

/// Paleta semántica de la app.
///
/// Cada widget pide los colores por su rol (`surface`, `accent`, `muted`...) en
/// vez de usar valores fijos, así todos los temas se aplican en la app.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceAlt,
    required this.sheet,
    required this.border,
    required this.borderStrong,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.accentSoft,
    required this.highlightText,
    required this.title,
    required this.body,
    required this.muted,
    required this.faint,
    required this.subtle,
    required this.track,
    required this.trackAlt,
    required this.danger,
    required this.success,
    required this.iconBg,
    required this.iconFg,
    this.accentGradient,
    this.scanlineColor,
    this.patternColor,
    this.contrastColor,
  });

  /// Fondo general de la pantalla (color plano).
  final Color background;

  /// Fondo de tarjetas.
  final Color surface;

  /// Fondo más elevado (hojas, campos de texto, chips).
  final Color surfaceHigh;

  /// Fondo alternativo para filas y grillas.
  final Color surfaceAlt;

  /// Fondo de hojas inferiores.
  final Color sheet;

  final Color border;
  final Color borderStrong;

  /// Color principal de la marca.
  final Color accent;
  final Color accentDeep;

  /// Texto/ícono sobre [accent].
  final Color onAccent;

  /// Fondo suave teñido de acento (tarjeta seleccionada).
  final Color accentSoft;

  /// Texto resaltado dentro de la tarjeta seleccionada.
  final Color highlightText;

  final Color title;
  final Color body;
  final Color muted;
  final Color faint;
  final Color subtle;

  /// Fondo de barras de progreso.
  final Color track;
  final Color trackAlt;

  final Color danger;
  final Color success;

  /// Fondo de los recuadros de ícono.
  final Color iconBg;
  final Color iconFg;

  /// Degradado de los botones principales.
  final LinearGradient? accentGradient;

  /// Color de la textura de líneas de pantalla LCD. `null` en temas sin LCD.
  final Color? scanlineColor;

  /// Color del decorado de flores y corazones. `null` en temas sin decorado.
  final Color? patternColor;

  /// Color de contraste (celeste en el tema 80s). `null` si el tema no tiene
  /// un segundo color destacado.
  final Color? contrastColor;

  static AppColors of(BuildContext context) {
    return Theme.of(context).extension<AppColors>() ?? dark;
  }

  // ------------------------------------------------------------------ paletas

  static const AppColors dark = AppColors(
    background: Color(0xFF101215),
    surface: Color(0xFF191C21),
    surfaceHigh: Color(0xFF23272E),
    surfaceAlt: Color(0xFF1D2127),
    sheet: Color(0xFF191C21),
    border: Color(0xFF2A2F37),
    borderStrong: Color(0xFF343A44),
    accent: Color(0xFFFFB74D),
    accentDeep: Color(0xFFFF8A3D),
    onAccent: Color(0xFF1A1305),
    accentSoft: Color(0xFF2A2318),
    highlightText: Color(0xFFFFE0B2),
    title: Color(0xFFF3F5F8),
    body: Color(0xFFE3E7ED),
    muted: Color(0xFF8A919C),
    faint: Color(0xFF6E7683),
    subtle: Color(0xFF5E6672),
    track: Color(0xFF2E333B),
    trackAlt: Color(0xFF33383F),
    danger: Color(0xFFEF9A9A),
    success: Color(0xFF7BD88F),
    iconBg: Color(0xFF2A2F37),
    iconFg: Color(0xFF9AA2AE),
  );

  static const AppColors light = AppColors(
    background: Color(0xFFF7F4EE),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF1ECE3),
    surfaceAlt: Color(0xFFFAF7F1),
    sheet: Color(0xFFFFFFFF),
    border: Color(0xFFE3DCCC),
    borderStrong: Color(0xFFD2C8B4),
    accent: Color(0xFFD9700F),
    accentDeep: Color(0xFFB85A06),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFDEFD9),
    highlightText: Color(0xFF8F4400),
    title: Color(0xFF221E19),
    body: Color(0xFF3A342C),
    muted: Color(0xFF7B7367),
    faint: Color(0xFF9A9184),
    subtle: Color(0xFFA79D8E),
    track: Color(0xFFE7E0D2),
    trackAlt: Color(0xFFDED6C5),
    danger: Color(0xFFC0392B),
    success: Color(0xFF2E7D32),
    iconBg: Color(0xFFF1ECE3),
    iconFg: Color(0xFF7B7367),
  );

  /// Paleta synthwave: morado profundo de base, celeste y cian pálido de
  /// contraste, y rosa fuerte como acento.
  static const AppColors vice = AppColors(
    background: Color(0xFF2B0B3F),
    surface: Color(0xFF360F4F),
    surfaceHigh: Color(0xFF43165F),
    surfaceAlt: Color(0xFF3A1157),
    sheet: Color(0xFF360F4F),
    border: Color(0xFF532A73),
    borderStrong: Color(0xFF6B3A8F),
    accent: Color(0xFFFF5FA8),
    accentDeep: Color(0xFF7EC8F0),
    onAccent: Color(0xFF2B0B3F),
    accentSoft: Color(0xFF4A1A66),
    highlightText: Color(0xFFFFD6E8),
    title: Color(0xFFFDF3FA),
    body: Color(0xFFEADDF3),
    muted: Color(0xFFB79ECC),
    faint: Color(0xFF9B84B4),
    subtle: Color(0xFFA78FBF),
    track: Color(0xFF4A1F66),
    trackAlt: Color(0xFF582B78),
    danger: Color(0xFFFF8FB0),
    success: Color(0xFF8FE3E0),
    iconBg: Color(0xFF43165F),
    iconFg: Color(0xFFD9C4EA),
    // Celeste de contraste para ondas, barra de progreso y botón de sync.
    contrastColor: Color(0xFF7EC8F0),
    // Degradado de botones: rosa → rosa claro. Ambos vivos, así el texto
    // oscuro se lee de punta a punta.
    accentGradient: LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [Color(0xFFFF5FA8), Color(0xFFF98EC8)],
    ),
  );

  /// Pantalla LCD del Motorola C115 en azul: fondo azul profundo con píxeles
  /// claros, como el backlight original.
  static const AppColors lcdBlue = AppColors(
    background: Color(0xFF06182B),
    surface: Color(0xFF0B2238),
    surfaceHigh: Color(0xFF102D47),
    surfaceAlt: Color(0xFF0C2841),
    sheet: Color(0xFF0B2238),
    border: Color(0xFF1B3E59),
    borderStrong: Color(0xFF2A5674),
    accent: Color(0xFF62D0FF),
    accentDeep: Color(0xFF2E90C4),
    onAccent: Color(0xFF02141F),
    accentSoft: Color(0xFF0E3350),
    highlightText: Color(0xFFB6EBFF),
    title: Color(0xFFE2F7FF),
    body: Color(0xFFC2E6F7),
    muted: Color(0xFF7BA4BC),
    faint: Color(0xFF5F89A3),
    subtle: Color(0xFF6E97B0),
    track: Color(0xFF16334B),
    trackAlt: Color(0xFF1D4260),
    danger: Color(0xFFFF8A80),
    success: Color(0xFF6FF0C4),
    iconBg: Color(0xFF102D47),
    iconFg: Color(0xFFA7D8EF),
    scanlineColor: Color(0x2262D0FF),
  );

  /// Pantalla LCD del Motorola C115 en verde. Es un LCD **reflectivo**: fondo
  /// verde salvia claro (sin retroiluminación) y píxeles oscuros para el texto,
  /// como se ve el teléfono a la luz del día.
  static const AppColors lcdGreen = AppColors(
    background: Color(0xFFA6BCA0),
    surface: Color(0xFFB4C8AD),
    surfaceHigh: Color(0xFFC0D2B9),
    surfaceAlt: Color(0xFFAEC3A7),
    sheet: Color(0xFFB4C8AD),
    border: Color(0xFF8CA083),
    borderStrong: Color(0xFF71886A),
    accent: Color(0xFF2F4A2E),
    accentDeep: Color(0xFF233A23),
    onAccent: Color(0xFFDDEBD5),
    accentSoft: Color(0xFF96AE8E),
    highlightText: Color(0xFF1D2C1B),
    title: Color(0xFF1E2E1C),
    body: Color(0xFF2C3D29),
    muted: Color(0xFF54684E),
    faint: Color(0xFF6A7F63),
    subtle: Color(0xFF62765C),
    track: Color(0xFF8EA586),
    trackAlt: Color(0xFF819876),
    danger: Color(0xFF7A2E24),
    success: Color(0xFF2F5C33),
    iconBg: Color(0xFF9DB395),
    iconFg: Color(0xFF3A5236),
    // La grilla del LCD se ve como líneas apenas más oscuras.
    scanlineColor: Color(0x141E2E1A),
  );

  /// Rosa pastel con crema y blanco: la estética de la carpeta decorada con
  /// flores y corazones.
  static const AppColors rose = AppColors(
    background: Color(0xFFFDF1F2),
    surface: Color(0xFFFFFBFB),
    surfaceHigh: Color(0xFFFCE7EA),
    surfaceAlt: Color(0xFFFDF4F5),
    sheet: Color(0xFFFFFBFB),
    border: Color(0xFFF3D3D8),
    borderStrong: Color(0xFFE8B4BD),
    accent: Color(0xFFD65A78),
    accentDeep: Color(0xFFB84361),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFCE0E6),
    highlightText: Color(0xFF99314E),
    title: Color(0xFF4A2A33),
    body: Color(0xFF5C3A44),
    muted: Color(0xFF9C7681),
    faint: Color(0xFFB895A0),
    subtle: Color(0xFFA98B95),
    track: Color(0xFFF3DBE0),
    trackAlt: Color(0xFFEFD2D8),
    danger: Color(0xFFC0392B),
    success: Color(0xFF3E8E5A),
    iconBg: Color(0xFFFACED8),
    iconFg: Color(0xFF9C7681),
    // Flores y corazones tenues sobre el fondo.
    patternColor: Color(0x1FD65A78),
  );

  static AppColors forId(AppThemeId id) {
    switch (id) {
      case AppThemeId.dark:
        return dark;
      case AppThemeId.light:
        return light;
      case AppThemeId.vice:
        return vice;
      case AppThemeId.lcdBlue:
        return lcdBlue;
      case AppThemeId.lcdGreen:
        return lcdGreen;
      case AppThemeId.rose:
        return rose;
    }
  }

  // ------------------------------------------------------- ThemeExtension API

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceHigh,
    Color? surfaceAlt,
    Color? sheet,
    Color? border,
    Color? borderStrong,
    Color? accent,
    Color? accentDeep,
    Color? onAccent,
    Color? accentSoft,
    Color? highlightText,
    Color? title,
    Color? body,
    Color? muted,
    Color? faint,
    Color? subtle,
    Color? track,
    Color? trackAlt,
    Color? danger,
    Color? success,
    Color? iconBg,
    Color? iconFg,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      sheet: sheet ?? this.sheet,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      highlightText: highlightText ?? this.highlightText,
      title: title ?? this.title,
      body: body ?? this.body,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      subtle: subtle ?? this.subtle,
      track: track ?? this.track,
      trackAlt: trackAlt ?? this.trackAlt,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      iconBg: iconBg ?? this.iconBg,
      iconFg: iconFg ?? this.iconFg,
      accentGradient: accentGradient,
      scanlineColor: scanlineColor,
      patternColor: patternColor,
      contrastColor: contrastColor,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      sheet: mix(sheet, other.sheet),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      accent: mix(accent, other.accent),
      accentDeep: mix(accentDeep, other.accentDeep),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      highlightText: mix(highlightText, other.highlightText),
      title: mix(title, other.title),
      body: mix(body, other.body),
      muted: mix(muted, other.muted),
      faint: mix(faint, other.faint),
      subtle: mix(subtle, other.subtle),
      track: mix(track, other.track),
      trackAlt: mix(trackAlt, other.trackAlt),
      danger: mix(danger, other.danger),
      success: mix(success, other.success),
      iconBg: mix(iconBg, other.iconBg),
      iconFg: mix(iconFg, other.iconFg),
      accentGradient: t < 0.5 ? accentGradient : other.accentGradient,
      scanlineColor: t < 0.5 ? scanlineColor : other.scanlineColor,
      patternColor: t < 0.5 ? patternColor : other.patternColor,
      contrastColor: t < 0.5 ? contrastColor : other.contrastColor,
    );
  }
}

/// Construye el [ThemeData] completo para un tema.
ThemeData buildAppTheme(AppThemeId id) {
  final colors = AppColors.forId(id);
  // El LCD verde es un fondo claro: usa esquema y barra de estado claros.
  final isLight =
      id == AppThemeId.light ||
      id == AppThemeId.lcdGreen ||
      id == AppThemeId.rose;

  final scheme = ColorScheme.fromSeed(
    seedColor: colors.accent,
    brightness: isLight ? Brightness.light : Brightness.dark,
  ).copyWith(
    primary: colors.accent,
    secondary: colors.accentDeep,
    surface: colors.surface,
    onSurface: colors.body,
    error: colors.danger,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: colors.surface,
    extensions: <ThemeExtension<dynamic>>[colors],
    // Iconos de la barra de estado legibles en cada tema.
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: colors.body),
      // Barras del sistema transparentes (edge-to-edge): si la de navegación
      // pinta un color, corta el fondo y se ve una costura.
      systemOverlayStyle: (isLight
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            statusBarIconBrightness: isLight
                ? Brightness.dark
                : Brightness.light,
            systemNavigationBarIconBrightness: isLight
                ? Brightness.dark
                : Brightness.light,
          ),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: colors.title,
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.border),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: colors.accent,
      thumbColor: colors.accent,
      inactiveTrackColor: colors.track,
    ),
    dividerTheme: DividerThemeData(color: colors.border),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.surfaceHigh,
      contentTextStyle: TextStyle(color: colors.body),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceHigh,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: colors.title,
      ),
      contentTextStyle: TextStyle(fontSize: 14, color: colors.body),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.sheet,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: colors.sheet,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceHigh,
      hintStyle: TextStyle(color: colors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(color: colors.body, fontSize: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.border),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colors.muted,
      textColor: colors.body,
    ),
    iconTheme: IconThemeData(color: colors.muted),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.accent
            : colors.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.accent.withValues(alpha: 0.4)
            : colors.track,
      ),
    ),
  );
}
