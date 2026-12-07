import 'dart:math' as math;

import 'media_art.dart';

/// De dónde sale el audio de una pista.
enum StationSource {
  /// Un archivo de audio local (mp3, m4a, wav, ogg, flac...).
  file,

  /// Una URL remota (streaming o un archivo alojado en internet).
  url;

  static StationSource fromName(Object? value) {
    return StationSource.values.firstWhere(
      (e) => e.name == value,
      orElse: () => StationSource.file,
    );
  }
}

/// Una pista de audio dentro de una radio.
///
/// La posición no se guarda: se calcula con el reloj global de la app.
/// `(ahora − salidaAlAireGlobal) % duración` — por eso una pista de 14 min
/// cuando la radio lleva 16 min va por el minuto 2.
class Track {
  Track({
    required this.id,
    required this.name,
    required this.source,
    required this.location,
    required this.frequency,
    this.duration,
    this.art,
    this.imagePath,
  });

  /// Identificador estable.
  final String id;

  /// Nombre visible.
  String name;

  /// Tipo de origen.
  StationSource source;

  /// Ruta absoluta del archivo o URL.
  String location;

  /// Duración de la pista. `null` mientras no se conoce, o si es un stream.
  Duration? duration;

  /// Dial ficticio (88.0 - 108.0) sólo para la estética del sintonizador.
  double frequency;

  /// Ícono de la pista (del set predefinido).
  MediaArt? art;

  /// Imagen propia de la pista (tiene prioridad sobre [art]).
  String? imagePath;

  /// Un stream en vivo no tiene duración: no se puede saltar a una posición.
  bool get isLiveStream => duration == null || duration!.inMilliseconds <= 0;

  /// Etiqueta tipo dial de FM.
  String get frequencyLabel => '${frequency.toStringAsFixed(1)} FM';

  /// Posición de esta pista según el reloj global.
  Duration livePositionAt(DateTime now, DateTime clockStart) {
    final d = duration;
    if (d == null || d.inMilliseconds <= 0) return Duration.zero;
    final elapsed = now.millisecondsSinceEpoch - clockStart.millisecondsSinceEpoch;
    if (elapsed <= 0) return Duration.zero;
    return Duration(milliseconds: elapsed % d.inMilliseconds);
  }

  /// Progreso de 0 a 1 según el reloj. `null` para streams sin duración.
  double? liveProgressAt(DateTime now, DateTime clockStart) {
    final d = duration;
    if (d == null || d.inMilliseconds <= 0) return null;
    return livePositionAt(now, clockStart).inMilliseconds / d.inMilliseconds;
  }

  /// Cuántas veces pasó la pista desde que la radio salió al aire.
  int lapAt(DateTime now, DateTime clockStart) {
    final d = duration;
    if (d == null || d.inMilliseconds <= 0) return 0;
    final elapsed = now.millisecondsSinceEpoch - clockStart.millisecondsSinceEpoch;
    if (elapsed <= 0) return 0;
    return elapsed ~/ d.inMilliseconds;
  }

  Track copyWith({
    String? name,
    Duration? duration,
    MediaArt? art,
    String? imagePath,
    bool clearImage = false,
  }) {
    return Track(
      id: id,
      name: name ?? this.name,
      source: source,
      location: location,
      frequency: frequency,
      duration: duration ?? this.duration,
      art: art ?? this.art,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'source': source.name,
    'location': location,
    'durationMs': duration?.inMilliseconds,
    'frequency': frequency,
    'art': art?.name,
    'imagePath': imagePath,
  };

  factory Track.fromJson(Map<String, dynamic> json) {
    final rawDuration = json['durationMs'];
    return Track(
      id: json['id'] as String? ?? 'tr_${DateTime.now().microsecondsSinceEpoch}',
      name: json['name'] as String? ?? 'Sin nombre',
      source: StationSource.fromName(json['source']),
      location: json['location'] as String? ?? '',
      duration: rawDuration is num && rawDuration.toInt() > 0
          ? Duration(milliseconds: rawDuration.toInt())
          : null,
      frequency: (json['frequency'] as num?)?.toDouble() ?? 88.0,
      art: json['art'] == null ? null : MediaArt.fromName(json['art']),
      imagePath: json['imagePath'] as String?,
    );
  }
}

/// Una radio: un conjunto propio de pistas que suenan contra el reloj global.
class RadioStation {
  RadioStation({
    required this.id,
    required this.name,
    required this.clockStart,
    List<Track>? tracks,
    this.activeTrackId,
    this.art,
    this.imagePath,
  }) : tracks = tracks ?? <Track>[];

  final String id;

  String name;

  /// Salida al aire de esta radio. En esta versión el reloj es global, así que
  /// todas comparten el mismo instante; se guarda por radio para poder
  /// migrar a relojes independientes sin romper los datos.
  DateTime clockStart;

  /// Pistas de la radio, en el orden del dial.
  List<Track> tracks;

  /// Pista recordada al volver a esta radio.
  String? activeTrackId;

  /// Ícono de la radio.
  MediaArt? art;

  /// Imagen propia de la radio.
  String? imagePath;

  Track? get activeTrack {
    final id = activeTrackId;
    if (id != null) {
      for (final t in tracks) {
        if (t.id == id) return t;
      }
    }
    return tracks.isEmpty ? null : tracks.first;
  }

  Track? trackById(String? id) {
    if (id == null) return null;
    for (final t in tracks) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Dial que le tocaría a una pista nueva.
  double nextFrequency() {
    if (tracks.isEmpty) return 88.0;
    final next = tracks.last.frequency + 0.4;
    return next > 107.9 ? 88.0 : next;
  }

  RadioStation copyWith({
    String? name,
    DateTime? clockStart,
    List<Track>? tracks,
    String? activeTrackId,
    MediaArt? art,
    String? imagePath,
    bool clearImage = false,
  }) {
    return RadioStation(
      id: id,
      name: name ?? this.name,
      clockStart: clockStart ?? this.clockStart,
      tracks: tracks ?? List<Track>.from(this.tracks),
      activeTrackId: activeTrackId ?? this.activeTrackId,
      art: art ?? this.art,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'clockStart': clockStart.millisecondsSinceEpoch,
    'tracks': tracks.map((t) => t.toJson()).toList(),
    'activeTrackId': activeTrackId,
    'art': art?.name,
    'imagePath': imagePath,
  };

  factory RadioStation.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    return RadioStation(
      id: json['id'] as String? ?? newId(),
      name: json['name'] as String? ?? 'Mi radio',
      clockStart: DateTime.fromMillisecondsSinceEpoch(
        (json['clockStart'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
      tracks: rawTracks is List
          ? rawTracks
                .whereType<Map<String, dynamic>>()
                .map(Track.fromJson)
                .where((t) => t.location.isNotEmpty)
                .toList()
          : <Track>[],
      activeTrackId: json['activeTrackId'] as String?,
      art: json['art'] == null ? null : MediaArt.fromName(json['art']),
      imagePath: json['imagePath'] as String?,
    );
  }
}

/// Genera identificadores estables y únicos.
String newId() {
  final rand = math.Random();
  final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = rand.nextInt(1 << 32).toRadixString(36);
  return 'st_${stamp}_$noise';
}
