import 'package:flutter/material.dart';

import '../audio/radio_engine.dart';
import '../models/station.dart';
import '../theme.dart';
import '../widgets/art_picker_sheet.dart';
import '../widgets/media_art_thumb.dart';
import '../widgets/now_playing_card.dart';
import '../widgets/radio_carousel.dart';
import '../widgets/radio_editor_dialog.dart';
import '../widgets/text_prompt_dialog.dart';
import '../widgets/track_carousel.dart';
import '../widgets/track_tile.dart';
import 'add_station_sheet.dart';
import 'settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.engine});

  final RadioEngine engine;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  RadioEngine get engine => widget.engine;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    engine.addListener(_onEngine);
    _onEngine();
  }

  void _onEngine() {
    if (!mounted) return;
    setState(() {});
    final message = engine.errorMessage;
    if (message != null && _lastError != message) {
      _lastError = message;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: 'Reintentar',
              textColor: AppColors.of(context).accent,
              onPressed: engine.resync,
            ),
          ),
        );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        engine.handleAppPaused();
      case AppLifecycleState.resumed:
        engine.handleAppResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        break;
    }
  }

  String? _lastError;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    engine.removeListener(_onEngine);
    super.dispose();
  }

  // ----------------------------------------------------------------- acciones

  Future<void> _createRadio() async {
    final draft = await showDialog<RadioDraft>(
      context: context,
      builder: (context) => RadioEditorDialog(onSystemFlow: engine.beginSystemFlow),
    );
    if (draft == null) return;
    final error = await engine.createRadio(draft.name, art: draft.art);
    if (!mounted) return;
    if (error != null) {
      _toast(error);
      return;
    }
    final created = engine.radios.isNotEmpty ? engine.radios.last : null;
    if (created != null) {
      if (draft.imagePath != null) {
        await engine.setRadioArt(created.id, imagePath: draft.imagePath);
      }
      await engine.selectRadio(created.id);
    }
  }

  Future<void> _editRadio(RadioStation radio) async {
    final draft = await showDialog<RadioDraft>(
      context: context,
      builder: (context) => RadioEditorDialog(
        initialName: radio.name,
        initialArt: radio.art,
        initialImagePath: radio.imagePath,
        isEditing: true,
        onSystemFlow: engine.beginSystemFlow,
      ),
    );
    if (draft == null) return;

    await engine.renameRadio(radio.id, draft.name);
    final imageChanged = draft.imagePath != radio.imagePath;
    if (draft.art != radio.art || imageChanged) {
      await engine.setRadioArt(
        radio.id,
        art: draft.art,
        imagePath: imageChanged ? draft.imagePath : null,
        clearImage: imageChanged && draft.imagePath == null,
      );
    }
  }

  Future<void> _deleteRadio(RadioStation radio) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar radio'),
        content: Text(
          '¿Querés eliminar "${radio.name}" y sus '
          '${radio.tracks.length} pistas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Eliminar',
              style: TextStyle(color: AppColors.of(context).danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await engine.deleteRadio(radio.id);
  }

  Future<void> _openAddTrack() async {
    final radio = engine.activeRadio;
    engine.beginSystemFlow();
    if (radio == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.of(context).sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => AddTrackSheet(engine: engine, radioId: radio.id),
    );
  }

  Future<void> _renameTrack(Track track) async {
    final radio = engine.activeRadio;
    if (radio == null) return;
    final name = await promptText(
      context,
      title: 'Cambiar nombre',
      initialText: track.name,
      hintText: 'Nombre de la pista',
    );
    if (name != null) {
      await engine.renameTrack(radio.id, track.id, name);
    }
  }

  Future<void> _changeTrackArt(Track track) async {
    final radio = engine.activeRadio;
    if (radio == null) return;
    final result = await pickArt(
      context,
      initialArt: track.art,
      initialImagePath: track.imagePath,
      title: 'Ícono de la pista',
    );
    if (result == null) return;
    final (art, imagePath) = result;
    await engine.setTrackArt(
      radio.id,
      track.id,
      art: art,
      imagePath: imagePath,
      clearImage: imagePath == null,
    );
  }

  /// Menú rápido de la pista desde el carrusel (mantener presionada).
  Future<void> _editTrackSheet(Track track) async {
    final radio = engine.activeRadio;
    if (radio == null) return;
    final colors = AppColors.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.of(context).sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: [
                  MediaArtThumb(
                    art: track.art,
                    imagePath: track.imagePath,
                    size: 36,
                    highlighted: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      track.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.title,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline_rounded),
              title: const Text('Cambiar nombre'),
              onTap: () => Navigator.of(context).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Cambiar ícono o imagen'),
              onTap: () => Navigator.of(context).pop('art'),
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded),
              title: const Text('Reiniciar el reloj'),
              subtitle: Text(
                'Todas las pistas vuelven al minuto 0',
                style: TextStyle(fontSize: 11, color: colors.muted),
              ),
              onTap: () => Navigator.of(context).pop('restart'),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: colors.danger,
              ),
              title: Text(
                'Quitar pista',
                style: TextStyle(color: colors.danger),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;
    // Deja que la hoja termine de cerrarse antes de abrir otro diálogo.
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    switch (action) {
      case 'rename':
        await _renameTrack(track);
      case 'art':
        await _changeTrackArt(track);
      case 'restart':
        await engine.restartClock();
      case 'delete':
        await _confirmRemoveTrack(track);
    }
  }

  Future<void> _confirmRemoveTrack(Track track) async {
    final radio = engine.activeRadio;
    if (radio == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar pista'),
        content: Text('¿Querés quitar "${track.name}" de esta radio?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Quitar',
              style: TextStyle(color: AppColors.of(context).danger),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await engine.removeTrack(radio.id, track.id);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final radio = engine.activeRadio;
    final colors = AppColors.of(context);

    return Scaffold(
      // Deja ver el degradado global que pinta `AppBackground`.
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Radio Custom'),
        actions: [
          if (radio != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (value) {
                if (value == 'rename') _editRadio(radio);
                if (value == 'delete') _deleteRadio(radio);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Text('Editar esta radio'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Eliminar esta radio'),
                ),
              ],
            ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => SettingsPage(engine: engine),
              ),
            ),
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Ajustes de sonido',
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: radio == null
          ? null
          : SizedBox(
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: colors.accentGradient,
                  color: colors.accentGradient == null ? colors.accent : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: colors.accent.withValues(alpha: 0.35),
                      blurRadius: 18,
                      spreadRadius: 1,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: FloatingActionButton.extended(
                  onPressed: _openAddTrack,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  foregroundColor: colors.onAccent,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Agregar pista',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: !engine.isReady
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 96),
                children: [
                  const _SectionLabel('TUS RADIOS'),
                  RadioCarousel(
                    radios: engine.radios,
                    activeRadioId: engine.activeRadioId,
                    onSelect: engine.selectRadio,
                    onAddRadio: _createRadio,
                    onEditRadio: _editRadio,
                  ),
                  const SizedBox(height: 18),
                  if (radio == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: _NoRadiosCard(),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: _buildRadioContent(radio),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildRadioContent(RadioStation radio) {
    final active = radio.trackById(engine.activeTrack?.id);
    final colors = AppColors.of(context);

    return ValueListenableBuilder<DateTime>(
      valueListenable: engine.tick,
      builder: (context, now, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (active != null)
              NowPlayingCard(
                track: active,
                now: now,
                radioStartedAt: engine.clockStart,
                isPlaying: engine.isPlaying,
                isTuning: engine.isTuning,
                tuningProgress: engine.tuningProgress,
                onPlayPause: engine.togglePlay,
                onResync: engine.resync,
              )
            else
              const _EmptyTracksCard(),
            const SizedBox(height: 18),
            Row(
              children: [
                Text(
                  'PISTAS',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${radio.tracks.length} '
                  '${radio.tracks.length == 1 ? 'pista' : 'pistas'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.subtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (radio.tracks.isNotEmpty)
                  Text(
                    'Tocá o deslizá',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.accent.withValues(alpha: 0.75),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (radio.tracks.isEmpty)
              const _EmptyTracksList()
            else
              TrackCarousel(
                tracks: radio.tracks,
                activeTrackId: active?.id,
                isPlaying: engine.isPlaying,
                onSelect: (track) => engine.tune(radio.id, track.id),
                onEdit: _editTrackSheet,
              ),
            if (radio.tracks.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...radio.tracks.map((track) {
                return TrackTile(
                  key: ValueKey(track.id),
                  track: track,
                  isActive: track.id == active?.id,
                  isPlaying: engine.isPlaying,
                  now: now,
                  clockStart: engine.clockStart,
                  onTap: () => engine.tune(radio.id, track.id),
                  onRename: () => _renameTrack(track),
                  onChangeArt: () => _changeTrackArt(track),
                  onRestartClock: engine.restartClock,
                  onDelete: () => _confirmRemoveTrack(track),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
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

class _NoRadiosCard extends StatelessWidget {
  const _NoRadiosCard();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          children: [
            Icon(Icons.radio_rounded, size: 46, color: colors.iconFg),
            const SizedBox(height: 14),
            Text(
              'Sin radios',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.body,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Creá tu primera radio con el botón "Nueva radio" de arriba.\n'
              'Después le agregás sus propias pistas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTracksCard extends StatelessWidget {
  const _EmptyTracksCard();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        child: Column(
          children: [
            Icon(Icons.playlist_add_rounded, size: 40, color: colors.iconFg),
            const SizedBox(height: 12),
            Text(
              'Esta radio está vacía',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: colors.body,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Agregá una pista para empezar a transmitir.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTracksList extends StatelessWidget {
  const _EmptyTracksList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Text(
        'Todavía no hay pistas en esta radio.\n'
        'Cada una queda al aire desde el reloj de la radio y podés '
        'cambiar entre ellas sin cortar nada.',
        textAlign: TextAlign.center,
        style: TextStyle(
          height: 1.5,
          fontSize: 13,
          color: AppColors.of(context).muted,
        ),
      ),
    );
  }
}
