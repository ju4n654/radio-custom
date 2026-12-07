import 'package:flutter/material.dart';

import '../models/media_art.dart';
import '../theme.dart';
import 'art_picker_sheet.dart';
import 'media_art_thumb.dart';

/// Diálogo para crear o editar una radio: nombre e ícono/imagen.
class RadioEditorDialog extends StatefulWidget {
  const RadioEditorDialog({
    super.key,
    this.initialName,
    this.initialArt,
    this.initialImagePath,
    this.isEditing = false,
    this.onSystemFlow,
  });

  final String? initialName;
  final MediaArt? initialArt;
  final String? initialImagePath;
  final bool isEditing;
  final VoidCallback? onSystemFlow;

  @override
  State<RadioEditorDialog> createState() => _RadioEditorDialogState();
}

/// Resultado del editor de radio.
class RadioDraft {
  const RadioDraft(this.name, this.art, this.imagePath);

  final String name;
  final MediaArt art;
  final String? imagePath;
}

class _RadioEditorDialogState extends State<RadioEditorDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName ?? '',
  );
  late MediaArt _art = widget.initialArt ?? MediaArt.music;
  late String? _imagePath = widget.initialImagePath;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _changeArt() async {
    final result = await pickArt(
      context,
      initialArt: _art,
      initialImagePath: _imagePath,
      title: 'Ícono de la radio',
    );
    if (result == null || !mounted) return;
    setState(() {
      _art = result.$1;
      _imagePath = result.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Editar radio' : 'Nueva radio'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: _changeArt,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  MediaArtThumb(
                    art: _art,
                    imagePath: _imagePath,
                    size: 64,
                    highlighted: true,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tocar para cambiar el ícono',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.of(context).muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Nombre de la radio',
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            widget.isEditing ? 'Guardar' : 'Crear',
            style: TextStyle(color: AppColors.of(context).accent),
          ),
        ),
      ],
    );
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(RadioDraft(name, _art, _imagePath));
  }
}
