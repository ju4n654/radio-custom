import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/media_art.dart';
import '../theme.dart';
import 'media_art_thumb.dart';

/// Selector de ícono o imagen para una radio o una pista.
///
/// Devuelve `(art, imagePath)`; si el usuario quita la imagen, `imagePath` es
/// cadena vacía y `art` mantiene el ícono elegido.
class ArtPickerSheet extends StatefulWidget {
  const ArtPickerSheet({
    super.key,
    required this.initialArt,
    required this.initialImagePath,
    this.title = 'Ícono',
    this.onSystemFlow,
  });

  final MediaArt? initialArt;
  final String? initialImagePath;
  final String title;
  final VoidCallback? onSystemFlow;

  @override
  State<ArtPickerSheet> createState() => _ArtPickerSheetState();
}

class _ArtPickerSheetState extends State<ArtPickerSheet> {
  late MediaArt _art = widget.initialArt ?? MediaArt.music;
  late String? _imagePath = widget.initialImagePath;

  Future<void> _pickImage() async {
    try {
      widget.onSystemFlow?.call();
      final file = await FilePicker.pickFile(
        type: FileType.image,
        dialogTitle: 'Elegí una imagen',
      );
      final path = file?.path;
      if (path == null || path.isEmpty) return;
      setState(() => _imagePath = path);
    } catch (_) {
      // Si el selector falla, se mantiene el ícono.
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _imagePath;
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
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
            widget.title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: colors.title,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              MediaArtThumb(
                art: _art,
                imagePath: image,
                size: 56,
                highlighted: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      image == null || image.isEmpty
                          ? 'Ícono: ${_art.label}'
                          : 'Imagen propia',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.body,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'La imagen tiene prioridad sobre el ícono.',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (image != null && image.isNotEmpty)
                IconButton(
                  onPressed: () => setState(() => _imagePath = null),
                  tooltip: 'Quitar imagen',
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickImage,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: colors.border),
              foregroundColor: colors.body,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.image_outlined, size: 18),
            label: const Text('Usar una imagen de la galería'),
          ),
          const SizedBox(height: 18),
          Text(
            'O ELEGÍ UN ÍCONO',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w700,
              color: AppColors.of(context).muted,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 210,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: MediaArt.values.length,
              itemBuilder: (context, index) {
                final art = MediaArt.values[index];
                final selected = art == _art;
                return InkWell(
                  onTap: () => setState(() => _art = art),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: selected
                          ? colors.accent.withValues(alpha: 0.16)
                          : colors.surfaceAlt,
                      border: Border.all(
                        color: selected ? colors.accent : colors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          artIcon(art),
                          size: 22,
                          color: selected ? colors.accent : colors.iconFg,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          art.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: selected
                                ? colors.highlightText
                                : colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop((_art, _imagePath)),
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Listo',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Abre el selector y devuelve el resultado, o `null` si se canceló.
Future<(MediaArt, String?)?> pickArt(
  BuildContext context, {
  MediaArt? initialArt,
  String? initialImagePath,
  String title = 'Ícono',
  VoidCallback? onSystemFlow,
}) async {
  return showModalBottomSheet<(MediaArt, String?)>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.forId(AppThemeId.dark).sheet,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => ArtPickerSheet(
      initialArt: initialArt,
      initialImagePath: initialImagePath,
      title: title,
      onSystemFlow: onSystemFlow,
    ),
  );
}

/// Comprueba que una ruta de imagen sigue existiendo (por si se borró).
bool imageExists(String? path) {
  if (path == null || path.isEmpty) return false;
  return File(path).existsSync();
}
