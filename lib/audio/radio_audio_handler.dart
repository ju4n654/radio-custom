import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../models/media_art.dart';
import '../models/station.dart';

/// Puente entre la app y el sistema operativo.
///
/// `audio_service` mantiene el reproductor vivo cuando la app pasa a segundo
/// plano y publica la notificación con los controles. La electrónica de la
/// radio (reloj, emisoras, íconos) sigue viviendo en [RadioEngine]; acá sólo se
/// expone lo que el sistema necesita: qué suena, cómo se pausa y cómo se pasa
/// a la pista siguiente.
class RadioAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  RadioAudioHandler({AudioPlayer? player}) : player = player ?? AudioPlayer();

  /// Reproductor real. Es el mismo objeto que usa el motor para sintonizar,
  /// así no hay dos reproductores peleando por el audio focus.
  final AudioPlayer player;

  /// Callbacks que el motor conecta para saltar de pista respetando el reloj.
  Future<void> Function()? onNext;
  Future<void> Function()? onPrevious;

  /// Emite la pista actual y su cola a la notificación y a la pantalla de
  /// bloqueo.
  Future<void> publish({
    required Track track,
    required RadioStation radio,
    required List<Track> queue,
    required Duration position,
    required bool playing,
    required MediaArt? radioArt,
    String? coverPath,
  }) async {
    mediaItem.add(
      MediaItem(
        id: track.id,
        title: track.name,
        album: radio.name,
        artist: track.isLiveStream ? 'EN VIVO' : track.frequencyLabel,
        duration: track.isLiveStream ? null : track.duration,
        artUri: _artUri(coverPath ?? track.imagePath ?? radio.imagePath),
        // Los íconos del set no son archivos, así que la portada se genera con
        // la paleta del tema activo (ver `NotificationArt`).
        extras: {
          'positionMs': position.inMilliseconds,
          'art': (track.art ?? radioArt ?? MediaArt.music).name,
        },
      ),
    );

    this.queue.add(
      queue
          .map(
            (t) => MediaItem(
              id: t.id,
              title: t.name,
              album: radio.name,
              artist: t.isLiveStream ? 'EN VIVO' : t.frequencyLabel,
              duration: t.isLiveStream ? null : t.duration,
              artUri: _artUri(t.imagePath ?? radio.imagePath),
            ),
          )
          .toList(),
    );

    if (playing != playbackState.value.playing) {
      playbackState.add(playbackState.value.copyWith(playing: playing));
    }
  }

  /// Refresca sólo la posición/estado sin reconstruir la cola.
  Future<void> updatePlayback({
    required bool playing,
    required Duration position,
    required Duration buffered,
  }) async {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: playing,
        updatePosition: position,
        bufferedPosition: buffered,
      ),
    );
  }

  // -------------------------------------------------------- controles sistema

  @override
  Future<void> play() async {
    playbackState.add(playbackState.value.copyWith(playing: true));
    await player.play();
  }

  @override
  Future<void> pause() async {
    playbackState.add(playbackState.value.copyWith(playing: false));
    await player.pause();
  }

  @override
  Future<void> stop() async {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        processingState: AudioProcessingState.idle,
      ),
    );
    await player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await player.seek(position);
    playbackState.add(playbackState.value.copyWith(updatePosition: position));
  }

  @override
  Future<void> skipToNext() async => onNext?.call();

  @override
  Future<void> skipToPrevious() async => onPrevious?.call();

  /// `queue` es la lista de pistas de la radio; al tocar una en la notificación
  /// se sintoniza esa.
  @override
  Future<void> skipToQueueItem(int index) async {
    final items = queue.value;
    if (index < 0 || index >= items.length) return;
    await onPlayQueueItem?.call(items[index].id);
  }

  /// El motor conecta aquí el salto por id.
  Future<void> Function(String trackId)? onPlayQueueItem;

  static Uri? _artUri(String? path) {
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    return Uri.file(path);
  }
}
