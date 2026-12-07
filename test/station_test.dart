import 'package:flutter_test/flutter_test.dart';
import 'package:radio_custom/models/media_art.dart';
import 'package:radio_custom/models/station.dart';

void main() {
  Track makeTrack({
    required Duration duration,
    String id = 'a',
    String name = 'Pista',
    MediaArt? art,
  }) {
    return Track(
      id: id,
      name: name,
      source: StationSource.file,
      location: '/tmp/a.mp3',
      duration: duration,
      frequency: 88.0,
      art: art,
    );
  }

  group('Reloj único para todas las radios', () {
    final clockStart = DateTime(2026, 1, 1, 12);

    test('todas las pistas avanzan con el mismo reloj', () {
      final corta = makeTrack(duration: const Duration(minutes: 10));
      final larga = makeTrack(duration: const Duration(minutes: 30));
      final now = clockStart.add(const Duration(minutes: 2, seconds: 30));

      expect(
        corta.livePositionAt(now, clockStart),
        const Duration(minutes: 2, seconds: 30),
      );
      expect(
        larga.livePositionAt(now, clockStart),
        const Duration(minutes: 2, seconds: 30),
      );
    });

    test('la pista más corta da la vuelta y suma el resto', () {
      // Caso del pedido: la radio lleva 16 min y la pista dura 14.
      final track = makeTrack(duration: const Duration(minutes: 14));
      final now = clockStart.add(const Duration(minutes: 16));

      expect(track.livePositionAt(now, clockStart), const Duration(minutes: 2));
    });

    test('varias vueltas siguen el mismo patrón', () {
      final track = makeTrack(duration: const Duration(minutes: 3));
      final now = clockStart.add(const Duration(minutes: 16));

      expect(track.livePositionAt(now, clockStart), const Duration(minutes: 1));
      expect(track.liveProgressAt(now, clockStart), closeTo(1 / 3, 1e-9));
      expect(track.lapAt(now, clockStart), 5);
    });

    test('si la pista dura más que el tiempo al aire, va por el inicio', () {
      final track = makeTrack(duration: const Duration(minutes: 40));
      final now = clockStart.add(const Duration(minutes: 16));

      expect(track.livePositionAt(now, clockStart), const Duration(minutes: 16));
    });

    test('agregar una pista tarde no la desfasa de las demás', () {
      final vieja = makeTrack(id: 'a', duration: const Duration(minutes: 20));
      final nueva = makeTrack(id: 'b', duration: const Duration(minutes: 20));
      final now = clockStart.add(const Duration(minutes: 45));

      expect(
        vieja.livePositionAt(now, clockStart),
        nueva.livePositionAt(now, clockStart),
      );
      expect(nueva.livePositionAt(now, clockStart), const Duration(minutes: 5));
    });

    test('un stream sin duración reporta posición cero', () {
      final track = Track(
        id: 'a',
        name: 'Online',
        source: StationSource.url,
        location: 'https://example.com/live',
        frequency: 90.0,
      );

      expect(track.isLiveStream, isTrue);
      expect(track.liveProgressAt(DateTime(2026, 1, 2), clockStart), isNull);
    });
  });

  group('Radios con sus propias pistas', () {
    test('cada radio tiene su lista y su pista activa', () {
      final rock = RadioStation(
        id: 'r1',
        name: 'Rock',
        clockStart: DateTime(2026),
        tracks: [
          makeTrack(id: 'a', duration: const Duration(minutes: 3), name: 'A'),
          makeTrack(id: 'b', duration: const Duration(minutes: 4), name: 'B'),
        ],
        activeTrackId: 'b',
        art: MediaArt.guitar,
      );
      final jazz = RadioStation(
        id: 'r2',
        name: 'Jazz',
        clockStart: DateTime(2026),
        tracks: [
          makeTrack(id: 'c', duration: const Duration(minutes: 5), name: 'C'),
        ],
        art: MediaArt.piano,
      );

      expect(rock.tracks.length, 2);
      expect(jazz.tracks.length, 1);
      expect(rock.activeTrack?.name, 'B');
      expect(rock.trackById('c'), isNull);
      expect(jazz.activeTrack?.name, 'C');
    });

    test('el dial de las pistas nuevas avanza y da la vuelta', () {
      final radio = RadioStation(
        id: 'r',
        name: 'R',
        clockStart: DateTime(2026),
      );

      expect(radio.nextFrequency(), 88.0);
      radio.tracks = [
        makeTrack(duration: const Duration(minutes: 3)),
      ];
      expect(radio.nextFrequency(), 88.4);
    });

    test('serializa una radio con pistas y sus íconos', () {
      final original = RadioStation(
        id: 'r1',
        name: 'Latina',
        clockStart: DateTime(2026, 3, 4),
        tracks: [
          makeTrack(
            id: 'a',
            duration: const Duration(seconds: 192),
            art: MediaArt.latin,
          ),
        ],
        activeTrackId: 'a',
        art: MediaArt.latin,
        imagePath: '/tmp/cover.png',
      );

      final restored = RadioStation.fromJson(original.toJson());

      expect(restored.id, 'r1');
      expect(restored.name, 'Latina');
      expect(restored.clockStart, DateTime(2026, 3, 4));
      expect(restored.tracks.length, 1);
      expect(restored.tracks.first.duration, const Duration(seconds: 192));
      expect(restored.tracks.first.art, MediaArt.latin);
      expect(restored.activeTrackId, 'a');
      expect(restored.art, MediaArt.latin);
      expect(restored.imagePath, '/tmp/cover.png');
    });

    test('descarta pistas sin origen al leer datos viejos', () {
      final restored = RadioStation.fromJson(<String, dynamic>{
        'id': 'r1',
        'name': 'Vieja',
        'tracks': [
          {'id': 'a', 'location': ''},
          {'id': 'b', 'location': '/tmp/b.mp3'},
        ],
      });

      expect(restored.tracks.length, 1);
      expect(restored.tracks.first.id, 'b');
    });
  });
}
