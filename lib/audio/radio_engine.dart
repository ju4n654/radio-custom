import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/media_art.dart';
import '../models/station.dart';
import '../services/radio_storage.dart';
import '../theme.dart';
import 'notification_art.dart';
import 'radio_audio_handler.dart';
import 'static_noise.dart';

/// Motor del "sintonizador".
///
/// Reglas de oro (y por qué no gasta recursos):
/// * Se mantiene **un único** reproductor de música: sólo suena la pista
///   sintonizada. Las demás no están reproduciéndose en paralelo.
/// * Aun así todas van "al mismo tiempo", porque hay un **reloj global**: la
///   posición de cada pista se calcula con él, no avanzando un reproductor por
///   cada una. Al cambiar, la pista entra por el punto exacto en que iría.
/// * Un segundo reproductor reproduce el ruido de sintonía, y sólo durante el
///   cambio (se para al terminar el barrido).
class RadioEngine extends ChangeNotifier {
  RadioEngine({
    required this.storage,
    required this.supportDir,
    RadioAudioHandler? audioHandler,
  }) : handler = audioHandler ?? RadioAudioHandler();

  final RadioStorage storage;
  final Directory supportDir;

  /// Reproductor + notificación del sistema. Su `player` es el único que
  /// reproduce la pista sintonizada, así el audio sigue en segundo plano.
  final RadioAudioHandler handler;

  AudioPlayer get _music => handler.player;
  final AudioPlayer _noise = AudioPlayer();

  /// Reloj global de emisión: todas las radios y pistas se ubican con él.
  DateTime _clockStart = DateTime.now();

  /// Reloj para que la UI refresque los diales sin reconstruir todo.
  final ValueNotifier<DateTime> tick = ValueNotifier(DateTime.now());

  List<RadioStation> _radios = <RadioStation>[];
  RadioSettings _settings = const RadioSettings();
  String? _activeRadioId;
  String? _activeTrackId;
  bool _ready = false;
  bool _isPlaying = false;
  bool _isTuning = false;
  double _tuningProgress = 0;
  String? _error;

  Timer? _clock;
  int _generation = 0;
  String? _noiseAssetPath;
  String? _loadedNoisePath;
  String? _coverKey;

  // ------------------------------------------------------------------ getters

  List<RadioStation> get radios => List.unmodifiable(_radios);
  RadioSettings get settings => _settings;

  /// Tema visual elegido por el usuario.
  AppThemeId get themeId => _settings.themeId;

  /// Cambia el tema y lo persiste. La UI escucha al motor, así que se aplica
  /// al instante sin reiniciar la app.
  Future<void> setTheme(AppThemeId id) async {
    if (id == _settings.themeId) return;
    await updateSettings(_settings.copyWith(themeId: id));
  }
  bool get isReady => _ready;
  bool get isPlaying => _isPlaying;
  bool get isTuning => _isTuning;
  double get tuningProgress => _tuningProgress;
  String? get errorMessage => _error;

  /// Salida al aire de la app: el reloj compartido.
  DateTime get clockStart => _clockStart;

  RadioStation? get activeRadio => _radioById(_activeRadioId);
  String? get activeRadioId => _activeRadioId;

  Track? get activeTrack => activeRadio?.trackById(_activeTrackId);

  /// Posición del reloj dentro de la pista activa (lo que "está sonando").
  Duration get livePosition {
    final track = activeTrack;
    if (track == null) return Duration.zero;
    return track.livePositionAt(DateTime.now(), _clockStart);
  }

  Track? trackById(String radioId, String trackId) =>
      _radioById(radioId)?.trackById(trackId);

  RadioStation? _radioById(String? id) {
    if (id == null) return null;
    for (final r in _radios) {
      if (r.id == id) return r;
    }
    return null;
  }

  // ---------------------------------------------------------------- arranque

  Future<void> init() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {
      // Sin sesión configurada el audio igual funciona en la mayoría de casos.
    }

    _radios = await storage.loadRadios();
    if (_radios.isEmpty) {
      _radios = await storage.loadLegacyRadios();
      if (_radios.isNotEmpty) await storage.saveRadios(_radios);
    }
    _settings = await storage.loadSettings();
    _clockStart = await storage.loadRadioStart() ?? DateTime.now();

    try {
      _noiseAssetPath = (await StaticNoiseGenerator.ensureFile(supportDir)).path;
    } catch (_) {
      _noiseAssetPath = null;
    }

    _music.errorStream.listen((e) {
      _error = 'Error de audio: ${e.message ?? e.code}';
      _isPlaying = false;
      _isTuning = false;
      _tuningProgress = 0;
      _cancelSweep();
      notifyListeners();
    });

    // El sistema puede pausar/reanudar desde la notificación o los auriculares:
    // la UI tiene que reflejarlo.
    _music.playingStream.listen((playing) {
      if (playing == _isPlaying) return;
      _isPlaying = playing;
      notifyListeners();
    });

    bindSystemControls();

    // El reloj es global: si no había pistas, arranca cuando se cree la primera
    // radio (ver `createRadio`).
    _clock = Timer.periodic(const Duration(milliseconds: 500), (_) {
      tick.value = DateTime.now();
    });

    _ready = true;

    // Arranque aleatorio: mueve el reloj para que la pista activa empiece en un
    // punto al azar, como sintonizar una radio que ya está al aire.
    if (_settings.randomStart) {
      await _applyRandomStart();
    }

    final remembered = await storage.loadActiveRadioId();
    final radio = _radioById(remembered) ?? (_radios.isEmpty ? null : _radios.first);
    if (radio != null) {
      _activeRadioId = radio.id;
      _activeTrackId = radio.activeTrack?.id;
      notifyListeners();
      unawaited(_loadActive(silent: true));
    } else {
      notifyListeners();
    }
  }

  /// Adelanta el reloj global a un instante al azar dentro de la pista activa.
  ///
  /// Como todas las pistas comparten el reloj, cada una queda en un punto
  /// distinto pero coherente con su propia duración.
  Future<void> _applyRandomStart() async {
    final radio = _radioById(_activeRadioId) ??
        (_radios.isEmpty ? null : _radios.first);
    final track = radio?.activeTrack;
    final duration = track?.duration;

    if (track == null || duration == null || duration.inMilliseconds <= 0) {
      // Sin pista con duración conocida no hay dónde sortear: reloj a cero.
      return;
    }

    // Offset aleatorio entre 0 y la duración de la pista activa.
    final offsetMs = math.Random().nextInt(duration.inMilliseconds);
    _clockStart = DateTime.now().subtract(Duration(milliseconds: offsetMs));
    await storage.saveRadioStart(_clockStart);
    notifyListeners();
  }

  /// Aplica (o no) el arranque aleatorio ahora mismo, sin reiniciar la app.
  Future<void> applyRandomStartNow() async {
    await _applyRandomStart();
    if (_isPlaying) await _loadActive();
  }

  // ------------------------------------------------------------------ radios

  /// Crea una radio y la deja lista con su primera pista (si se indica).
  Future<String?> createRadio(String name, {MediaArt? art}) async {
    final clean = name.trim();
    if (clean.isEmpty) return 'La radio necesita un nombre.';
    final existing = _radios.any(
      (r) => r.name.toLowerCase() == clean.toLowerCase(),
    );
    if (existing) return 'Ya existe una radio con ese nombre.';

    final radio = RadioStation(
      id: newId(),
      name: clean,
      clockStart: _clockStart,
      art: art ?? MediaArt.music,
    );
    _radios = <RadioStation>[..._radios, radio];

    // La primera radio marca la salida al aire global.
    if (_radios.length == 1) {
      _clockStart = DateTime.now();
      await storage.saveRadioStart(_clockStart);
    }

    await storage.saveRadios(_radios);
    notifyListeners();
    return null;
  }

  Future<String?> renameRadio(String id, String name) async {
    final radio = _radioById(id);
    if (radio == null) return 'La radio no existe.';
    final clean = name.trim();
    if (clean.isEmpty) return 'El nombre no puede estar vacío.';
    radio.name = clean;
    await storage.saveRadios(_radios);
    notifyListeners();
    return null;
  }

  Future<String?> setRadioArt(
    String id, {
    MediaArt? art,
    String? imagePath,
    bool clearImage = false,
  }) async {
    final radio = _radioById(id);
    if (radio == null) return 'La radio no existe.';
    if (art != null) radio.art = art;
    if (clearImage) {
      radio.imagePath = null;
    } else if (imagePath != null) {
      radio.imagePath = await _copyImage(imagePath, 'radio_$id');
    }
    await storage.saveRadios(_radios);
    notifyListeners();
    return null;
  }

  /// Elimina una radio junto con sus archivos locales.
  Future<void> deleteRadio(String id) async {
    final radio = _radioById(id);
    if (radio == null) return;

    final wasActive = _activeRadioId == id;
    _radios = _radios.where((r) => r.id != id).toList();

    if (wasActive) {
      _generation++;
      _cancelSweep();
      await _music.stop();
      _isPlaying = false;
      _isTuning = false;
      _tuningProgress = 0;
      _activeRadioId = _radios.isEmpty ? null : _radios.first.id;
      _activeTrackId = _radios.isEmpty
          ? null
          : _radioById(_activeRadioId)?.activeTrack?.id;
      if (_radios.isNotEmpty) {
        unawaited(_loadActive(silent: true));
      }
    }

    await storage.saveRadios(_radios);
    await storage.saveActiveRadioId(_activeRadioId);
    notifyListeners();

    for (final track in radio.tracks) {
      if (track.source == StationSource.file) {
        unawaited(_deleteQuietly(track.location));
      }
    }
  }

  /// Cambia de radio conservando su propia pista y su punto del reloj.
  Future<void> selectRadio(String id) async {
    final radio = _radioById(id);
    if (radio == null) return;
    if (id == _activeRadioId) return;

    final wasPlaying = _isPlaying;
    _activeRadioId = id;
    _activeTrackId = radio.activeTrack?.id;
    await storage.saveActiveRadioId(id);
    notifyListeners();

    if (radio.tracks.isEmpty) {
      _generation++;
      await _music.stop();
      _isPlaying = false;
      _isTuning = false;
      _tuningProgress = 0;
      notifyListeners();
      return;
    }
    await _loadActive(silent: !wasPlaying);
  }

  // ------------------------------------------------------------------ pistas

  /// Agrega un archivo local a una radio. Devuelve `null` si salió bien.
  Future<String?> addTrackFile(
    String radioId,
    String path, {
    String? name,
    MediaArt? art,
    String? imagePath,
  }) async {
    try {
      final file = File(path);
      if (!await file.exists()) return 'No se pudo leer el archivo elegido.';
      final library = Directory(
        '${supportDir.path}${Platform.pathSeparator}stations',
      );
      await library.create(recursive: true);
      final id = newId();
      final target = File(
        '${library.path}${Platform.pathSeparator}$id${_extensionOf(path)}',
      );
      await file.copy(target.path);
      final copiedImage = imagePath == null
          ? null
          : await _copyImage(imagePath, 'track_$id');
      return await _addTrack(
        radioId,
        id: id,
        source: StationSource.file,
        location: target.path,
        name: name ?? _fileNameWithoutExtension(path),
        art: art,
        imagePath: copiedImage,
      );
    } catch (e) {
      return 'No se pudo guardar el archivo en la app.';
    }
  }

  /// Agrega una URL a una radio.
  Future<String?> addTrackUrl(
    String radioId,
    String url, {
    String? name,
    MediaArt? art,
    String? imagePath,
  }) async {
    final trimmed = url.trim();
    if (!(trimmed.startsWith('http://') || trimmed.startsWith('https://'))) {
      return 'La dirección debe empezar con http:// o https://';
    }
    final copiedImage = imagePath == null
        ? null
        : await _copyImage(imagePath, 'track_${newId()}');
    return _addTrack(
      radioId,
      source: StationSource.url,
      location: trimmed,
      name: name ?? _hostName(trimmed),
      art: art,
      imagePath: copiedImage,
    );
  }

  Future<String?> _addTrack(
    String radioId, {
    String? id,
    required StationSource source,
    required String location,
    required String name,
    MediaArt? art,
    String? imagePath,
  }) async {
    final radio = _radioById(radioId);
    if (radio == null) return 'La radio no existe.';

    final duration = await _probeDuration(source, location);
    if (duration != null && duration.inMilliseconds <= 0) {
      return 'Ese audio parece estar vacío.';
    }

    final track = Track(
      id: id ?? newId(),
      name: name.trim().isEmpty ? 'Pista sin nombre' : name.trim(),
      source: source,
      location: location,
      duration: duration,
      frequency: radio.nextFrequency(),
      art: art ?? MediaArt.music,
      imagePath: imagePath,
    );
    radio.tracks = <Track>[...radio.tracks, track];
    radio.activeTrackId ??= track.id;

    await storage.saveRadios(_radios);
    notifyListeners();

    if (radio.id == _activeRadioId && _activeTrackId == null) {
      _activeTrackId = track.id;
      await tune(radio.id, track.id);
    }
    return null;
  }

  Future<String?> renameTrack(String radioId, String trackId, String name) async {
    final track = trackById(radioId, trackId);
    if (track == null) return 'La pista no existe.';
    final clean = name.trim();
    if (clean.isEmpty) return 'El nombre no puede estar vacío.';
    track.name = clean;
    await storage.saveRadios(_radios);
    notifyListeners();
    return null;
  }

  Future<String?> setTrackArt(
    String radioId,
    String trackId, {
    MediaArt? art,
    String? imagePath,
    bool clearImage = false,
  }) async {
    final track = trackById(radioId, trackId);
    if (track == null) return 'La pista no existe.';
    if (art != null) track.art = art;
    if (clearImage) {
      track.imagePath = null;
    } else if (imagePath != null) {
      track.imagePath = await _copyImage(imagePath, 'track_${track.id}');
    }
    await storage.saveRadios(_radios);
    notifyListeners();
    return null;
  }

  Future<void> removeTrack(String radioId, String trackId) async {
    final radio = _radioById(radioId);
    if (radio == null) return;

    final removed = radio.trackById(trackId);
    final wasActiveTrack =
        radioId == _activeRadioId && trackId == _activeTrackId;
    final wasPlaying = _isPlaying;

    radio.tracks = radio.tracks.where((t) => t.id != trackId).toList();
    if (radio.activeTrackId == trackId) {
      radio.activeTrackId = radio.tracks.isEmpty ? null : radio.tracks.first.id;
    }

    if (wasActiveTrack) {
      _generation++;
      _cancelSweep();
      await _music.stop();
      _isPlaying = false;
      _isTuning = false;
      _tuningProgress = 0;
      _activeTrackId = radio.activeTrackId;
      if (_activeTrackId != null) {
        unawaited(_loadActive(silent: !wasPlaying));
      }
    }

    await storage.saveRadios(_radios);
    notifyListeners();

    if (removed != null && removed.source == StationSource.file) {
      unawaited(_deleteQuietly(removed.location));
    }
    if (removed?.imagePath != null) {
      unawaited(_deleteQuietly(removed!.imagePath!));
    }
  }

  // ------------------------------------------------------------- sintonización

  /// Sintoniza una pista de una radio. Si ya estaba activa y sonando, no hace
  /// nada; si estaba en silencio, la enciende.
  Future<void> tune(String radioId, String trackId) async {
    final radio = _radioById(radioId);
    final track = radio?.trackById(trackId);
    if (radio == null || track == null) return;

    if (radioId != _activeRadioId) {
      _activeRadioId = radioId;
      await storage.saveActiveRadioId(radioId);
    }

    if (trackId == _activeTrackId) {
      if (!_isPlaying) await togglePlay();
      return;
    }

    _activeTrackId = trackId;
    radio.activeTrackId = trackId;
    await storage.saveRadios(_radios);
    notifyListeners();
    await _loadActive();
  }

  /// Fuerza la re-sincronización de la pista activa con el reloj.
  /// Si el audio está apagado, sólo re-posiciona: no enciende el sonido.
  Future<void> resync() async {
    if (activeTrack == null) return;
    _error = null;
    await _loadActive(silent: !_isPlaying);
  }

  /// Encender/apagar el audio. Apagado no "pausa" la emisión: el reloj sigue
  /// corriendo, así que al volver entra por el minuto que va en vivo.
  Future<void> togglePlay() async {
    if (_isPlaying) {
      _isPlaying = false;
      _generation++;
      _cancelSweep();
      await _music.pause();
      await handler.updatePlayback(
        playing: false,
        position: _music.position,
        buffered: _music.bufferedPosition,
      );
      notifyListeners();
      return;
    }
    if (activeTrack == null) return;
    await _loadActive();
  }

  /// Reinicia el reloj global: todas las pistas vuelven a su minuto 0.
  Future<void> restartClock() async {
    _clockStart = DateTime.now();
    await storage.saveRadioStart(_clockStart);
    notifyListeners();
    if (_isPlaying) await _loadActive();
  }

  Future<void> _loadActive({bool silent = false}) async {
    final radio = activeRadio;
    final track = radio?.trackById(_activeTrackId) ?? radio?.activeTrack;
    if (radio == null || track == null) return;

    _activeTrackId = track.id;
    radio.activeTrackId = track.id;

    final token = ++_generation;
    final sweepTotal = Duration(
      milliseconds: _settings.tuningDurationMs.clamp(150, 4000),
    );

    if (!silent) {
      _isTuning = true;
      _tuningProgress = 0;
      _error = null;
      notifyListeners();
      if (_settings.noiseEnabled) {
        unawaited(_runNoiseSweep(sweepTotal));
      }
    }

    // Durante el barrido la música entra baja y sube mientras el ruido se va.
    if (!silent) {
      try {
        await _music.setVolume(0);
      } catch (_) {
        // Si falla, se corrige al final del barrido.
      }
    }

    try {
      final duration = await _applyTrackToPlayer(track);
      if (token != _generation) return;

      if (duration != null && track.duration != duration) {
        track.duration = duration;
        await storage.saveRadios(_radios);
        notifyListeners();
      }
    } catch (e) {
      if (token != _generation) return;
      _error = 'No se pudo sintonizar "${track.name}". '
          '${track.source == StationSource.url ? 'Verificá la conexión o la URL.' : 'Puede que el archivo se haya movido.'}';
      _isPlaying = false;
      _isTuning = false;
      _tuningProgress = 0;
      notifyListeners();
      return;
    }

    if (token != _generation) return;

    if (silent) {
      // Al iniciar, la app queda en "espera": la pista ya está posicionada y
      // suena en cuanto se toca "Encender".
      _isPlaying = false;
      notifyListeners();
      return;
    }

    unawaited(_music.play());
    _isPlaying = true;
    unawaited(_publishNow(playing: true));

    if (!_settings.noiseEnabled) {
      _finishTuning();
      return;
    }

    // La música entra (sube de 0 a 1) justo mientras el ruido se retira.
    final fadeIn = sweepTotal * 0.45;
    final steps = (fadeIn.inMilliseconds / 40).clamp(1, 100).round();
    for (var i = 1; i <= steps; i++) {
      if (token != _generation) return;
      final t = i / steps;
      unawaited(_music.setVolume(_settings.musicVolume * t * t));
      await Future<void>.delayed(
        Duration(milliseconds: (fadeIn.inMilliseconds / steps).round()),
      );
    }

    if (token != _generation) return;
    _finishTuning();
  }

  void _finishTuning() {
    _isTuning = false;
    _tuningProgress = 0;
    unawaited(_music.setVolume(_settings.musicVolume));
    notifyListeners();
  }

  /// Publica en la notificación qué pista suena y su cola.
  Future<void> _publishNow({required bool playing}) async {
    final radio = activeRadio;
    final track = activeTrack;
    if (radio == null || track == null) return;
    try {
      // Portada con la paleta del tema activo, para que la notificación y la
      // pantalla de bloqueo se sientan parte de la app.
      final coverPath = await _coverFor(track, radio);

      await handler.publish(
        track: track,
        radio: radio,
        queue: radio.tracks,
        position: _music.position,
        playing: playing,
        radioArt: radio.art,
        coverPath: coverPath,
      );
      await handler.updatePlayback(
        playing: playing,
        position: _music.position,
        buffered: _music.bufferedPosition,
      );
    } catch (_) {
      // Si el sistema no acepta la notificación, el audio sigue igual.
    }
  }

  /// Carátula cacheada por tema + ícono + imagen propia.
  Future<String?> _coverFor(Track track, RadioStation radio) async {
    final custom = track.imagePath ?? radio.imagePath;
    if (custom != null && custom.isNotEmpty && File(custom).existsSync()) {
      return custom;
    }

    final art = track.art ?? radio.art ?? MediaArt.music;
    final key = '${_settings.themeId.name}_${art.name}';
    final dir = Directory(
      '${supportDir.path}${Platform.pathSeparator}notif_art',
    );

    // Al cambiar de tema hay que regenerar la portada.
    if (_coverKey != key) {
      _coverKey = key;
      await NotificationArt.clearCache(dir);
    }

    return NotificationArt.build(
      cacheDir: dir,
      cacheKey: key,
      colors: AppColors.forId(_settings.themeId),
      art: art,
    );
  }

  /// Manda al reproductor la pista con la posición que le toca por reloj.
  /// Devuelve la duración detectada, si la pista no la tenía.
  Future<Duration?> _applyTrackToPlayer(Track track) async {
    final now = DateTime.now();
    var position = track.livePositionAt(now, _clockStart);
    Duration? detected;

    await _music.stop();

    if (track.source == StationSource.url) {
      detected = await _music
          .setUrl(track.location, initialPosition: position)
          .timeout(const Duration(seconds: 20));
    } else {
      final file = File(track.location);
      if (!await file.exists()) {
        throw FileSystemException('El archivo no existe', track.location);
      }
      detected = await _music
          .setFilePath(track.location, initialPosition: position)
          .timeout(const Duration(seconds: 20));
    }

    final effective = detected ?? track.duration;
    if (effective != null && effective.inMilliseconds > 0) {
      if (position >= effective) {
        position = Duration(
          milliseconds: position.inMilliseconds % effective.inMilliseconds,
        );
        await _music.seek(position);
      }
      await _music.setLoopMode(LoopMode.one);
    } else {
      await _music.setLoopMode(LoopMode.off);
    }

    return detected;
  }

  // ------------------------------------------------------------------ ajustes

  Future<void> updateSettings(RadioSettings next) async {
    final themeChanged = next.themeId != _settings.themeId;
    _settings = next;
    await storage.saveSettings(next);
    if (_isPlaying && !_isTuning) {
      await _music.setVolume(next.musicVolume);
    }
    notifyListeners();

    // La carátula de la notificación usa el tema: se regenera al cambiarlo.
    if (themeChanged && _isPlaying) {
      unawaited(_publishNow(playing: true));
    }
  }

  /// Reproduce el sonido de cambio ahora (para escucharlo desde Ajustes).
  Future<void> previewTuningSound() async {
    await _runNoiseSweep(
      Duration(milliseconds: _settings.tuningDurationMs.clamp(150, 4000)),
      preview: true,
    );
  }

  /// Copia un archivo de sonido propio a un lugar permanente y lo activa.
  Future<String?> setCustomNoise(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return 'No se pudo leer el sonido elegido.';
      final target = File(
        '${supportDir.path}${Platform.pathSeparator}noise${_extensionOf(path)}',
      );
      if (await target.exists()) await target.delete();
      await file.copy(target.path);
      _loadedNoisePath = null;
      await updateSettings(_settings.copyWith(customNoisePath: target.path));
      return null;
    } catch (e) {
      return 'No se pudo usar ese sonido.';
    }
  }

  Future<void> restoreDefaultNoise() async {
    final custom = _settings.customNoisePath;
    _loadedNoisePath = null;
    await updateSettings(_settings.copyWith(clearCustomNoise: true));
    if (custom != null) unawaited(_deleteQuietly(custom));
  }

  // --------------------------------------------------------------- internals

  /// Reproductor reutilizable para medir duraciones.
  ///
  /// Antes se creaba uno por cada pista y su `dispose()` no se esperaba: el
  /// volcado de un ANR mostró decenas de hilos de ExoPlayer acumulados, que
  /// terminaban ahogando la app en el emulador.
  AudioPlayer? _probe;

  Future<Duration?> _probeDuration(StationSource source, String location) async {
    final probe = _probe ??= AudioPlayer();
    try {
      Duration? duration;
      if (source == StationSource.url) {
        duration = await probe
            .setUrl(location)
            .timeout(const Duration(seconds: 15));
      } else {
        final file = File(location);
        if (!await file.exists()) return null;
        duration = await probe
            .setFilePath(location)
            .timeout(const Duration(seconds: 15));
      }
      if (duration == null || duration.inMilliseconds <= 0) return null;
      return duration;
    } catch (_) {
      // URLs de streaming en vivo no reportan duración: quedan como "en vivo".
      return null;
    } finally {
      // Libera la fuente (y sus hilos) antes de la próxima medición.
      try {
        await probe.stop();
      } catch (_) {}
    }
  }

  /// Barrido de sintonía: sube el ruido, espera y lo baja con un pequeño
  /// "sweep" de volumen para que se sienta como mover el dial.
  Future<void> _runNoiseSweep(Duration total, {bool preview = false}) async {
    final path = _settings.customNoisePath ?? _noiseAssetPath;
    if (path == null) return;
    final token = _generation;

    try {
      if (_loadedNoisePath != path || _noise.duration == null) {
        await _noise.setFilePath(path);
        await _noise.setLoopMode(LoopMode.one);
        _loadedNoisePath = path;
      }
      await _noise.seek(Duration.zero);
      await _noise.setVolume(0);
      unawaited(_noise.play());
    } catch (_) {
      // Si el sonido propio está dañado, vuelve al generado por la app.
      if (_settings.customNoisePath != null && _noiseAssetPath != null) {
        _loadedNoisePath = null;
        unawaited(updateSettings(_settings.copyWith(clearCustomNoise: true)));
      }
      return;
    }

    final steps = (total.inMilliseconds / 40).ceil().clamp(8, 200);
    for (var i = 0; i <= steps; i++) {
      if (!preview && token != _generation) return;
      final t = i / steps;
      final curve = _sweepCurve(t);
      await _noise.setVolume(curve * _settings.noiseVolume);
      if (!preview) {
        if (token != _generation) return;
        _tuningProgress = t;
        notifyListeners();
      }
      await Future<void>.delayed(
        Duration(milliseconds: (total.inMilliseconds / steps).round()),
      );
    }

    if (!preview && token != _generation) return;
    await _noise.setVolume(0);
    await _noise.pause();
    if (!preview) _tuningProgress = 0;
  }

  /// 0 → 1 rápido, luego sostiene y cae.
  double _sweepCurve(double t) {
    if (t < 0.22) return (t / 0.22).clamp(0.0, 1.0);
    if (t < 0.5) return 1.0;
    return ((1.0 - (t - 0.5) / 0.5)).clamp(0.0, 1.0);
  }

  void _cancelSweep() {
    unawaited(_noise.setVolume(0));
    unawaited(_noise.pause());
  }

  Future<String?> _copyImage(String sourcePath, String prefix) async {
    try {
      final file = File(sourcePath);
      if (!await file.exists()) return null;
      final dir = Directory('${supportDir.path}${Platform.pathSeparator}art');
      await dir.create(recursive: true);
      final target = File(
        '${dir.path}${Platform.pathSeparator}$prefix${_extensionOf(sourcePath)}',
      );
      if (await target.exists()) await target.delete();
      await file.copy(target.path);
      return target.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Sin importancia: queda huérfana en la app.
    }
  }

  static String _fileNameWithoutExtension(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  static String _extensionOf(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return '';
    final ext = name.substring(dot);
    return ext.length > 1 && ext.length <= 6 ? ext.toLowerCase() : '';
  }

  static String _hostName(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return 'Radio online';
    return uri.host.replaceFirst('www.', '');
  }

  // ------------------------------------------------------- ciclo de vida app

  /// Compatibilidad: abrir un diálogo del sistema ya no afecta al audio.
  void beginSystemFlow() {}

  /// La app pasa a segundo plano. Con `audio_service` el audio **sigue
  /// sonando** en la notificación, así que no se toca nada.
  Future<void> handleAppPaused() async {}

  /// Al volver, se refresca el punto del reloj que va en vivo (el reproductor
  /// pudo quedar un poco atrás mientras la UI estaba dormida).
  Future<void> handleAppResumed() async {
    if (!_isPlaying || activeTrack == null) return;
    if (activeTrack!.isLiveStream) return;
    try {
      final target = activeTrack!.livePositionAt(DateTime.now(), _clockStart);
      if ((target - _music.position).abs() > const Duration(seconds: 2)) {
        await _music.seek(target);
      }
    } catch (_) {
      // Si el reproductor está ocupado, el próximo reenganche lo corrige.
    }
  }

  /// Conecta los controles de la notificación (siguiente/anterior y elegir
  /// una pista de la cola) con la lógica del reloj.
  void bindSystemControls() {
    handler
      ..onNext = _playRelative
      ..onPrevious = _playRelativePrevious
      ..onPlayQueueItem = (trackId) async {
        final radio = activeRadio;
        if (radio == null) return;
        await tune(radio.id, trackId);
      };
  }

  Future<void> _playRelative() async {
    final radio = activeRadio;
    final track = activeTrack;
    if (radio == null || track == null || radio.tracks.isEmpty) return;
    final index = radio.tracks.indexWhere((t) => t.id == track.id);
    final next = radio.tracks[(index + 1) % radio.tracks.length];
    await tune(radio.id, next.id);
  }

  Future<void> _playRelativePrevious() async {
    final radio = activeRadio;
    final track = activeTrack;
    if (radio == null || track == null || radio.tracks.isEmpty) return;
    final index = radio.tracks.indexWhere((t) => t.id == track.id);
    final prev =
        radio.tracks[(index - 1 + radio.tracks.length) % radio.tracks.length];
    await tune(radio.id, prev.id);
  }

  @override
  void dispose() {
    _clock?.cancel();
    tick.dispose();
    // El reproductor pertenece al handler (audio_service lo administra).
    unawaited(_noise.dispose());
    unawaited(_probe?.dispose());
    super.dispose();
  }
}
