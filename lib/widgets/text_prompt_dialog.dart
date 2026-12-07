import 'package:flutter/material.dart';

import '../theme.dart';

/// Diálogo para pedir un texto (renombrar radio o pista).
///
/// El `TextEditingController` vive dentro del `State` del diálogo y se libera
/// en su `dispose`, es decir recién cuando la ruta terminó de salir. Liberarlo
/// desde afuera apenas se cerraba el diálogo rompía el árbol de widgets y
/// mostraba la pantalla roja de error.
class TextPromptDialog extends StatefulWidget {
  const TextPromptDialog({
    super.key,
    required this.title,
    required this.initialText,
    this.hintText = 'Nombre',
    this.confirmLabel = 'Guardar',
  });

  final String title;
  final String initialText;
  final String hintText;
  final String confirmLabel;

  @override
  State<TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<TextPromptDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  late final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Selecciona todo el texto para que renombrar sea rápido.
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        focusNode: _focus,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: widget.hintText),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            widget.confirmLabel,
            style: TextStyle(color: AppColors.of(context).accent),
          ),
        ),
      ],
    );
  }
}

/// Abre el diálogo y devuelve el texto, o `null` si se canceló.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  required String initialText,
  String hintText = 'Nombre',
  String confirmLabel = 'Guardar',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => TextPromptDialog(
      title: title,
      initialText: initialText,
      hintText: hintText,
      confirmLabel: confirmLabel,
    ),
  );
}
