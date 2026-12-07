import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/media_art.dart';
import '../models/station.dart';
import '../theme.dart';

/// Ajustes generales de la app.
class RadioSettings {
  const RadioSettings({
    this.musicVolume = 1.0,
    this.noiseEnabled = true,
    this.noiseVolume = 0.35,
    this.tuningDurationMs = 900,
    this.customNoisePath,
    this.themeId = AppThemeId.dark,
    this.randomStart = false,
  });

  /// Volumen general de la música (0 a 1).
  final double musicVolume;

  /// Si el ruido de sintonía suena al cambiar de pista.
  final bool noiseEnabled;

  /// Volumen del ruido de sintonía (0 a 1).
  final double noiseVolume;

  /// Cuánto dura el "barrido" de sintonía al cambiar (ms).
  final int tuningDurationMs;

  /// Archivo de sonido propio para el cambio de pista.
  final String? customNoisePath;

  /// Tema visual elegido.
  final AppThemeId themeId;

  /// Si al abrir la app el reloj arranca en un punto al azar de cada pista.
  final bool randomStart;

  RadioSettings copyWith({
    double? musicVolume,
    bool? noiseEnabled,
    double? noiseVolume,
    int? tuningDurationMs,
    String? customNoisePath,
    bool clearCustomNoise = false,
    AppThemeId? themeId,
    bool? randomStart,
  }) {
    return RadioSettings(
      musicVolume: musicVolume ?? this.musicVolume,
      noiseEnabled: noiseEnabled ?? this.noiseEnabled,
      noiseVolume: noiseVolume ?? this.noiseVolume,
      tuningDurationMs: tuningDurationMs ?? this.tuningDurationMs,
      customNoisePath: clearCustomNoise
          ? null
          : (customNoisePath ?? this.customNoisePath),
      themeId: themeId ?? this.themeId,
      randomStart: randomStart ?? this.randomStart,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'musicVolume': musicVolume,
    'noiseEnabled': noiseEnabled,
    'noiseVolume': noiseVolume,
    'tuningDurationMs': tuningDurationMs,
    'customNoisePath': customNoisePath,
    'themeId': themeId.name,
    'randomStart': randomStart,
  };

  factory RadioSettings.fromJson(Map<String, dynamic> json) {
    return RadioSettings(
      musicVolume: (json['musicVolume'] as num?)?.toDouble() ?? 1.0,
      noiseEnabled: json['noiseEnabled'] as bool? ?? true,
      noiseVolume: (json['noiseVolume'] as num?)?.toDouble() ?? 0.35,
      tuningDurationMs: (json['tuningDurationMs'] as num?)?.toInt() ?? 900,
      customNoisePath: json['customNoisePath'] as String?,
      themeId: AppThemeId.fromName(json['themeId']),
      randomStart: json['randomStart'] as bool? ?? false,
    );
  }
}

/// Guarda radios, pistas y ajustes en el almacenamiento del dispositivo.
class RadioStorage {
  RadioStorage({SharedPreferencesAsync? preferences})
    : _prefs = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const String _radiosKey = 'radio.radios.v3';
  static const String _settingsKey = 'radio.settings.v1';
  static const String _activeRadioKey = 'radio.activeRadio.v3';
  static const String _clockKey = 'radio.clock.v1';

  // ------------------------------------------------------------------ radios

  Future<List<RadioStation>> loadRadios() async {
    final raw = await _prefs.getString(_radiosKey);
    if (raw == null || raw.isEmpty) return <RadioStation>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <RadioStation>[];
      return decoded.whereType<Map<String, dynamic>>().map(RadioStation.fromJson).toList();
    } catch (_) {
      return <RadioStation>[];
    }
  }

  Future<void> saveRadios(List<RadioStation> radios) {
    final raw = jsonEncode(radios.map((r) => r.toJson()).toList());
    return _prefs.setString(_radiosKey, raw);
  }

  Future<String?> loadActiveRadioId() => _prefs.getString(_activeRadioKey);

  Future<void> saveActiveRadioId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeRadioKey);
    } else {
      await _prefs.setString(_activeRadioKey, id);
    }
  }

  // ------------------------------------------------------------------- reloj

  /// Momento en que salió al aire la app. Es el reloj global que comparten
  /// todas las radios y pistas.
  Future<DateTime?> loadRadioStart() async {
    final raw = await _prefs.getString(_clockKey);
    if (raw == null || raw.isEmpty) return null;
    final millis = int.tryParse(raw);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> saveRadioStart(DateTime start) =>
      _prefs.setString(_clockKey, start.millisecondsSinceEpoch.toString());

  // ------------------------------------------------- descobrir datos viejos

  /// Migra el formato anterior (una sola lista plana de emisoras) a una radio
  /// llamada "Mi radio", para no perder el dial al actualizar la app.
  Future<List<RadioStation>> loadLegacyRadios() async {
    final raw = await _prefs.getString('radio.stations.v2') ??
        await _prefs.getString('radio.stations.v1');
    if (raw == null || raw.isEmpty) return <RadioStation>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <RadioStation>[];
      final tracks = <Track>[];
      DateTime? oldest;
      for (final item in decoded.whereType<Map<String, dynamic>>()) {
        final track = Track.fromJson(item);
        if (track.location.isEmpty) continue;
        tracks.add(track);
        final millis = (item['startedAt'] as num?)?.toInt();
        if (millis != null) {
          final date = DateTime.fromMillisecondsSinceEpoch(millis);
          if (oldest == null || date.isBefore(oldest)) oldest = date;
        }
      }
      if (tracks.isEmpty) return <RadioStation>[];
      final start = oldest ?? DateTime.now();
      if (await loadRadioStart() == null) await saveRadioStart(start);
      return <RadioStation>[
        RadioStation(
          id: newId(),
          name: 'Mi radio',
          clockStart: start,
          tracks: tracks,
          activeTrackId: tracks.first.id,
          art: MediaArt.music,
        ),
      ];
    } catch (_) {
      return <RadioStation>[];
    }
  }

  // ----------------------------------------------------------------- ajustes

  Future<RadioSettings> loadSettings() async {
    final raw = await _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const RadioSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return const RadioSettings();
      return RadioSettings.fromJson(decoded);
    } catch (_) {
      return const RadioSettings();
    }
  }

  Future<void> saveSettings(RadioSettings settings) {
    return _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
