import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../audio/radio_engine.dart';
import '../services/radio_storage.dart';
import '../theme.dart';

/// Ajustes: tema visual, volumen de música, ruido de sintonía y sonido propio.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.engine});

  final RadioEngine engine;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late RadioSettings _settings = widget.engine.settings;

  Future<void> _update(RadioSettings next) async {
    setState(() => _settings = next);
    await widget.engine.updateSettings(next);
  }

  Future<void> _pickNoise() async {
    try {
      widget.engine.beginSystemFlow();
      final file = await FilePicker.pickFile(
        type: FileType.audio,
        dialogTitle: 'Elegí un sonido para el cambio de pista',
      );
      final path = file?.path;
      if (path == null || path.isEmpty) return;
      final error = await widget.engine.setCustomNoise(path);
      if (!mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      setState(() => _settings = widget.engine.settings);
    } catch (_) {
      // Si el selector falla, se mantiene el ruido generado.
    }
  }

  Future<void> _previewNoise() async {
    await widget.engine.previewTuningSound();
  }

  Future<void> _restoreDefaultNoise() async {
    await widget.engine.restoreDefaultNoise();
    if (!mounted) return;
    setState(() => _settings = widget.engine.settings);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final customPath = _settings.customNoisePath;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          const _SectionTitle('TEMA'),
          _ThemePicker(
            selected: _settings.themeId,
            onSelect: (id) => _update(_settings.copyWith(themeId: id)),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('AL INICIAR'),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  secondary: Icon(
                    Icons.shuffle_rounded,
                    color: colors.accent,
                    size: 20,
                  ),
                  title: const Text('Empezar en un punto al azar'),
                  subtitle: Text(
                    'Al abrir la app, el reloj arranca en un minuto cualquiera '
                    'de la pista activa, como si la radio ya estuviera al aire.',
                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                  activeThumbColor: colors.accent,
                  value: _settings.randomStart,
                  onChanged: (v) async {
                    await _update(_settings.copyWith(randomStart: v));
                    if (v) await widget.engine.applyRandomStartNow();
                  },
                ),
                if (_settings.randomStart) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.casino_outlined,
                      color: colors.accent,
                      size: 20,
                    ),
                    title: const Text('Sortear ahora'),
                    subtitle: Text(
                      'Prueba el efecto sin cerrar la app.',
                      style: TextStyle(fontSize: 11, color: colors.muted),
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      widget.engine.beginSystemFlow();
                      await widget.engine.applyRandomStartNow();
                      if (!mounted) return;
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Reloj movido a un punto al azar.'),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('VOLUMEN'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 8),
                      const Text('Música'),
                      const Spacer(),
                      Text(
                        '${(_settings.musicVolume * 100).round()}%',
                        style: TextStyle(color: colors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                  Slider(
                    value: _settings.musicVolume,
                    onChanged: (v) =>
                        _update(_settings.copyWith(musicVolume: v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('CAMBIO DE PISTA'),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Ruido de sintonía'),
                  subtitle: Text(
                    'Suena al pasar de una pista a otra, como un dial real.',
                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                  activeThumbColor: colors.accent,
                  value: _settings.noiseEnabled,
                  onChanged: (v) =>
                      _update(_settings.copyWith(noiseEnabled: v)),
                ),
                if (_settings.noiseEnabled) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('Volumen del ruido'),
                            const Spacer(),
                            Text(
                              '${(_settings.noiseVolume * 100).round()}%',
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _settings.noiseVolume,
                          onChanged: (v) =>
                              _update(_settings.copyWith(noiseVolume: v)),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('Duración del barrido'),
                            const Spacer(),
                            Text(
                              '${(_settings.tuningDurationMs / 1000).toStringAsFixed(1)} s',
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _settings.tuningDurationMs.toDouble(),
                          min: 300,
                          max: 3000,
                          divisions: 27,
                          onChanged: (v) => _update(
                            _settings.copyWith(tuningDurationMs: v.round()),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sonido del cambio',
                          style: TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          customPath == null
                              ? 'Ruido generado por la app (sin archivos extra).'
                              : _fileName(customPath),
                          style: TextStyle(fontSize: 11, color: colors.muted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickNoise,
                                icon: const Icon(
                                  Icons.audiotrack_rounded,
                                  size: 18,
                                ),
                                label: const Text('Elegir sonido'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: _previewNoise,
                              tooltip: 'Escuchar',
                              style: IconButton.styleFrom(
                                backgroundColor: colors.surfaceHigh,
                                foregroundColor: colors.accent,
                              ),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                              ),
                            ),
                            if (customPath != null) ...[
                              const SizedBox(width: 8),
                              IconButton.outlined(
                                onPressed: _restoreDefaultNoise,
                                tooltip: 'Volver al ruido generado',
                                icon: const Icon(
                                  Icons.restart_alt_rounded,
                                  size: 18,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('CÓMO FUNCIONA'),
          Card(
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bullet(
                    'Sólo se reproduce la pista sintonizada: un solo stream '
                    'activo, poco gasto de batería y datos.',
                  ),
                  SizedBox(height: 10),
                  _Bullet(
                    'Todas las pistas comparten un reloj. Su posición se '
                    'calcula con él, así que van en paralelo sin estar '
                    'sonando a la vez.',
                  ),
                  SizedBox(height: 10),
                  _Bullet(
                    'Si silenciás y volvés más tarde, entrás por el minuto que '
                    'va en vivo, como prender la radio.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _fileName(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    return name.isEmpty ? path : name;
  }
}

/// Selector visual de tema: una grilla con la paleta de cada uno.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.selected, required this.onSelect});

  final AppThemeId selected;
  final ValueChanged<AppThemeId> onSelect;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemCount: AppThemeId.values.length,
      itemBuilder: (context, index) {
        final id = AppThemeId.values[index];
        return _ThemeCard(
          id: id,
          selected: id == selected,
          onTap: () => onSelect(id),
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final AppThemeId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final preview = AppColors.forId(id);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? colors.accentSoft : colors.surface,
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mini vista previa de la paleta.
            // Mini vista previa: el color de fondo plano del tema, con una
            // franja del acento abajo.
            Container(
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                color: preview.background,
                border: Border.all(
                  color: preview.border,
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 5,
                      width: 26,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: preview.title,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 5,
                      width: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: preview.accentGradient ??
                            LinearGradient(
                              colors: [preview.accent, preview.accentDeep],
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  id.icon,
                  size: 14,
                  color: selected ? colors.accent : colors.muted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    id.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? colors.highlightText : colors.body,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 2,
          fontWeight: FontWeight.w700,
          color: AppColors.of(context).muted,
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Icon(Icons.circle, size: 5, color: colors.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: colors.muted,
            ),
          ),
        ),
      ],
    );
  }
}
