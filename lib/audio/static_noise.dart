import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Genera el "ruido de radio" (estática) que suena al cambiar de emisora.
///
/// No se incluye ningún audio en el proyecto: el WAV se sintetiza una sola vez
/// y se guarda en el almacenamiento interno de la app (~70 KB), así funciona
/// sin conexión y sin permisos.
class StaticNoiseGenerator {
  StaticNoiseGenerator._();

  static const int sampleRate = 22050;

  /// Duración del archivo sintetizado. Se reproduce en bucle.
  static const double seconds = 1.8;

  /// Ruta del WAV generado dentro de [directory].
  static Future<File> ensureFile(Directory directory) async {
    final file = File('${directory.path}${Platform.pathSeparator}static_radio.wav');
    if (await file.exists() && await file.length() > 1024) {
      return file;
    }
    await directory.create(recursive: true);
    await file.writeAsBytes(_buildWav(), flush: true);
    return file;
  }

  /// Sintetiza hiss + crepitar + un leve zumbido, con un toque de "sweep" para
  /// que suene a sintonizador de radio y no a un soplido plano.
  static Uint8List _buildWav() {
    final total = (sampleRate * seconds).round();
    final samples = Int16List(total);
    final rand = math.Random(1234);

    double lowpass = 0.0;
    double humPhase = 0.0;
    double crackle = 0.0;
    const humHz = 58.0;

    for (var i = 0; i < total; i++) {
      final white = rand.nextDouble() * 2.0 - 1.0;

      // Paso alto de un polo: saca el retumbe grave y deja el "hiss".
      lowpass = lowpass + 0.28 * (white - lowpass);
      final hiss = white - lowpass;

      // Crepitidos: picos aleatorios que decaen rápido.
      if (rand.nextDouble() < 0.0009) {
        crackle = (rand.nextDouble() * 2.0 - 1.0) * 0.9;
      } else {
        crackle *= 0.86;
      }

      // Zumbido suave de red eléctrica.
      humPhase += 2 * math.pi * humHz / sampleRate;
      final hum = math.sin(humPhase) * 0.05;

      // Sutil barrido de amplitud para que respire.
      final breath =
          0.82 + 0.18 * math.sin(2 * math.pi * i / (sampleRate * 0.7));

      final value = (hiss * 0.5 + crackle * 0.35 + hum) * 0.55 * breath;
      final clamped = value.clamp(-1.0, 1.0);
      samples[i] = (clamped * 32767).round();
    }

    return _wrapPcm16Wav(samples, sampleRate, channels: 1);
  }

  /// Arma un contenedor WAV (RIFF) con PCM 16 bits.
  static Uint8List _wrapPcm16Wav(
    Int16List samples,
    int sampleRate, {
    int channels = 1,
  }) {
    final dataSize = samples.lengthInBytes;
    final byteRate = sampleRate * channels * 2;
    final blockAlign = channels * 2;
    final bytes = BytesBuilder();
    final header = ByteData(44);

    void ascii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        header.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    ascii(0, 'RIFF');
    header.setUint32(4, 36 + dataSize, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    header.setUint32(16, 16, Endian.little); // tamaño del bloque fmt
    header.setUint16(20, 1, Endian.little); // PCM
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, 16, Endian.little); // bits por muestra
    ascii(36, 'data');
    header.setUint32(40, dataSize, Endian.little);

    bytes.add(header.buffer.asUint8List());
    bytes.add(samples.buffer.asUint8List(0, dataSize));
    return bytes.toBytes();
  }
}
