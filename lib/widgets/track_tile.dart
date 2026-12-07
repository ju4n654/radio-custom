import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/station.dart';
import '../theme.dart';
import 'media_art_thumb.dart';

/// Fila de una pista en el dial: ícono, nombre, estado de emisión y progreso.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.isActive,
    required this.isPlaying,
    required this.now,
    required this.clockStart,
    required this.onTap,
    required this.onRename,
    required this.onChangeArt,
    required this.onRestartClock,
    required this.onDelete,
  });

  final Track track;
  final bool isActive;
  final bool isPlaying;
  final DateTime now;
  final DateTime clockStart;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onChangeArt;
  final VoidCallback onRestartClock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final progress = track.liveProgressAt(now, clockStart);
    final position = track.livePositionAt(now, clockStart);
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isActive ? colors.surfaceHigh : Colors.transparent,
          border: Border.all(
            color: isActive ? colors.borderStrong : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            MediaArtThumb(
              art: track.art,
              imagePath: track.imagePath,
              size: 34,
              highlighted: isActive,
            ),
            const SizedBox(width: 10),
            AnimatedOnda(
              playing: isPlaying && isActive,
              active: isActive,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          track.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isActive ? colors.highlightText : colors.body,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SourceBadge(track: track),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _subtitle(track, position),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (isActive && progress != null) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        backgroundColor: colors.trackAlt,
                        valueColor: AlwaysStoppedAnimation(colors.accent),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Opciones',
              icon: Icon(Icons.more_vert, size: 18, color: colors.faint),
              onSelected: (value) {
                if (value == 'rename') onRename();
                if (value == 'art') onChangeArt();
                if (value == 'restart') onRestartClock();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Text('Cambiar nombre'),
                ),
                PopupMenuItem(
                  value: 'art',
                  child: Text('Cambiar ícono o imagen'),
                ),
                PopupMenuItem(
                  value: 'restart',
                  child: Text('Reiniciar el reloj (todas al minuto 0)'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Quitar pista'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _subtitle(Track track, Duration position) {
    if (track.isLiveStream) {
      return isActive ? 'EN VIVO · stream sin duración' : 'Stream en vivo';
    }
    final pos = _mmss(position);
    final total = _mmss(track.duration!);
    final lap = track.lapAt(now, clockStart) + 1;
    return '$pos / $total · vuelta $lap';
  }

  static String _mmss(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final isUrl = track.source == StationSource.url;
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.iconBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUrl ? Icons.wifi_tethering : Icons.folder_outlined,
            size: 10,
            color: colors.muted,
          ),
          const SizedBox(width: 3),
          Text(
            track.frequencyLabel,
            style: TextStyle(
              fontSize: 9,
              color: colors.muted,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Barritas animadas de "está sonando".
class AnimatedOnda extends StatefulWidget {
  const AnimatedOnda({super.key, required this.playing, required this.active});

  final bool playing;
  final bool active;

  @override
  State<AnimatedOnda> createState() => _AnimatedOndaState();
}

class _AnimatedOndaState extends State<AnimatedOnda>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedOnda old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = widget.playing
        ? colors.accent
        : (widget.active ? colors.accentDeep : colors.trackAlt);
    return SizedBox(
      width: 22,
      height: 24,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _WavePainter(
              phase: _controller.value,
              color: color,
              animate: widget.playing,
            ),
          );
        },
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.phase,
    required this.color,
    required this.animate,
  });

  final double phase;
  final Color color;
  final bool animate;

  static const List<double> _base = [0.35, 0.75, 1.0, 0.55, 0.8];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final count = _base.length;
    final gap = size.width / (count + 1);
    for (var i = 0; i < count; i++) {
      final wave = animate
          ? 0.35 + 0.65 * (0.5 + 0.5 * math.sin((phase * 2 * math.pi) + i * 1.1))
          : 1.0;
      final h = size.height * _base[i] * wave;
      final x = gap * (i + 1);
      final centerY = size.height / 2;
      canvas.drawLine(
        Offset(x, centerY - h / 2),
        Offset(x, centerY + h / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.phase != phase || old.color != color || old.animate != animate;
}
