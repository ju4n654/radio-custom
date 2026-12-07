import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../audio/radio_engine.dart';
import '../models/media_art.dart';
import '../theme.dart';
import '../widgets/art_picker_sheet.dart';
import '../widgets/media_art_thumb.dart';

/// Hoja inferior para sumar pistas a una radio: archivos locales o una URL,
/// con su ícono o imagen.
class AddTrackSheet extends StatefulWidget {
  const AddTrackSheet({super.key, required this.engine, required this.radioId});

  final RadioEngine engine;
  final String radioId;

  @override
  State<AddTrackSheet> createState() => _AddTrackSheetState();
}

class _AddTrackSheetState extends State<AddTrackSheet> {
  final TextEditingController _urlController = TextEditingController();
  MediaArt _art = MediaArt.music;
  String? _imagePath;
  bool _busy = false;
  String? _error;

  static const List<String> _audioExtensions = [
    'mp3',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'oga',
    'opus',
    'flac',
    'weba',
  ];

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _changeArt() async {
    final result = await pickArt(
      context,
      initialArt: _art,
      initialImagePath: _imagePath,
      title: 'Ícono de la pista',
    );
    if (result == null || !mounted) return;
    setState(() {
      _art = result.$1;
      _imagePath = result.$2;
    });
  }

  Future<void> _pickFiles() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      widget.engine.beginSystemFlow();
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _audioExtensions,
        dialogTitle: 'Elegí pistas de audio',
        androidOptions: const AndroidOptions(),
      );
      if (files.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      String? failure;
      var added = 0;
      for (final file in files) {
        final path = file.path;
        if (path == null || path.isEmpty) {
          failure ??= 'No se pudo leer "${file.name}".';
          continue;
        }
        final error = await widget.engine.addTrackFile(
          widget.radioId,
          path,
          name: _clean(file.name),
          art: _art,
          imagePath: _imagePath,
        );
        if (error != null) {
          failure ??= error;
        } else {
          added++;
        }
      }
      if (!mounted) return;
      if (failure != null) {
        setState(() {
          _busy = false;
          _error = added == 0 ? failure : 'Se agregaron $added, pero: $failure';
        });
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'No se pudo abrir el selector de archivos.';
      });
    }
  }

  Future<void> _addUrl() async {
    final url = _urlController.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.engine.addTrackUrl(
      widget.radioId,
      url,
      art: _art,
      imagePath: _imagePath,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  static String _clean(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colors.borderStrong,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Text(
              'Agregar pista',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.title,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Entra al reloj de la radio: si la radio lleva 16 min y la pista '
              'dura 14, empieza en el minuto 2.',
              style: TextStyle(fontSize: 12, color: colors.muted),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _changeArt,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: colors.surfaceAlt,
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    MediaArtThumb(
                      art: _art,
                      imagePath: _imagePath,
                      size: 40,
                      highlighted: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (_imagePath == null || _imagePath!.isEmpty)
                                ? 'Ícono: ${_art.label}'
                                : 'Imagen propia',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.body,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tocar para cambiar ícono o imagen',
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.faint,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (_busy)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Leyendo el audio…',
                      style: TextStyle(fontSize: 13, color: colors.muted),
                    ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickFiles,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                alignment: Alignment.centerLeft,
                side: BorderSide(color: colors.border),
                foregroundColor: colors.body,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.library_music_outlined, size: 20),
              label: const Text(
                'Elegir archivos del dispositivo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'o una URL',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'https://... mp3, m3u8 o stream de radio',
                prefixIcon: Icon(Icons.link_rounded, size: 20),
              ),
              onSubmitted: (_) => _busy ? null : _addUrl(),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _addUrl,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Sintonizar URL',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(fontSize: 12, color: colors.danger),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
