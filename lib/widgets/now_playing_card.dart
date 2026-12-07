import 'package:flutter/material.dart';

import '../models/station.dart';
import '../theme.dart';
import 'media_art_thumb.dart';

/// Tarjeta superior: la pista sintonizada y su estado en vivo.
class NowPlayingCard extends StatelessWidget {
  const NowPlayingCard({
    super.key,
    required this.track,
    required this.now,
    required this.radioStartedAt,
    required this.isPlaying,
    required this.isTuning,
    required this.tuningProgress,
    required this.onPlayPause,
    required this.onResync,
  });

  final Track track;
  final DateTime now;
  final DateTime radioStartedAt;
  final bool isPlaying;
  final bool isTuning;
  final double tuningProgress;
  final VoidCallback onPlayPause;
  final VoidCallback onResync;

  @override
  Widget build(BuildContext context) {
    final progress = track.liveProgressAt(now, radioStartedAt);
    final position = track.livePositionAt(now, radioStartedAt);
    final total = track.duration;
    final colors = AppColors.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _LiveDot(active: isPlaying && !isTuning),
                const SizedBox(width: 8),
                Text(
                  isTuning
                      ? 'SINTONIZANDO…'
                      : (isPlaying ? 'AL AIRE' : 'EN ESPERA'),
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                    color: isTuning
                        ? colors.accentDeep
                        : (isPlaying ? colors.success : colors.muted),
                  ),
                ),
                const Spacer(),
                Text(
                  track.frequencyLabel,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: colors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MediaArtThumb(
                  art: track.art,
                  imagePath: track.imagePath,
                  size: 44,
                  highlighted: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    track.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: colors.title,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isTuning) _TuningBar(progress: tuningProgress),
            const SizedBox(height: 14),
            if (total == null)
              Text(
                'Stream en vivo · sin duración conocida',
                style: TextStyle(fontSize: 12, color: colors.muted),
              )
            else ...[
              Row(
                children: [
                  Text(
                    _mmss(position),
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _mmss(total),
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 5,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(color: colors.track),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (progress ?? 0).clamp(0.0, 1.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            // Rosa → celeste en el tema 80s; color plano en
                            // los temas que no tienen brillo definido.
                            gradient: isPlaying && colors.contrastColor != null
                                ? LinearGradient(
                                    colors: [
                                      colors.accent,
                                      colors.contrastColor!,
                                    ],
                                  )
                                : null,
                            color: isPlaying && colors.contrastColor != null
                                ? null
                                : (isPlaying ? colors.accent : colors.muted),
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
                  _Waveform(active: isPlaying, colors: colors),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Radio al aire hace ${_elapsed(now, radioStartedAt)} · '
                      'todas van por este reloj',
                      style: TextStyle(fontSize: 11, color: colors.faint),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: isPlaying ? null : colors.accentGradient,
                        color: isPlaying
                            ? colors.surfaceHigh
                            : (colors.accentGradient == null
                                  ? colors.accent
                                  : null),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: FilledButton.icon(
                        onPressed: onPlayPause,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: isPlaying
                              ? colors.body
                              : colors.onAccent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(
                          isPlaying ? 'Silenciar' : 'Encender',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: onResync,
                  tooltip: 'Re-sincronizar con el reloj',
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceHigh,
                    // En el tema 80s el celeste es el color de contraste.
                    foregroundColor: colors.contrastColor ?? colors.accent,
                    padding: const EdgeInsets.all(14),
                  ),
                  icon: const Icon(Icons.sync_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _mmss(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  static String _elapsed(DateTime now, DateTime start) {
    final d = now.difference(start);
    if (d.isNegative) return '0 min';
    if (d.inHours > 0) {
      return '${d.inHours} h ${d.inMinutes.remainder(60)} min';
    }
    if (d.inMinutes > 0) return '${d.inMinutes} min';
    return '${d.inSeconds} s';
  }
}

/// Barrita que se mueve mientras suena el ruido de sintonía.
class _TuningBar extends StatelessWidget {
  const _TuningBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            minHeight: 3,
            backgroundColor: colors.track,
            valueColor: AlwaysStoppedAnimation(colors.accentDeep),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'SINTONIZANDO…',
          style: TextStyle(
            fontSize: 9.5,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w700,
            color: colors.accentDeep,
          ),
        ),
      ],
    );
  }
}

/// Pequeña onda decorativa con el color de contraste del tema.
///
/// En el tema 80s es celeste, para que ese color aparezca también cerca del
/// progreso y no sólo en el punto de "al aire".
class _Waveform extends StatelessWidget {
  const _Waveform({required this.active, required this.colors});

  final bool active;
  final AppColors colors;

  // Alturas fijas: dan la sensación de una forma de onda sin animación.
  static const List<double> _bars = [0.4, 0.75, 1.0, 0.55, 0.85, 0.45];

  @override
  Widget build(BuildContext context) {
    final color = active ? (colors.contrastColor ?? colors.accent) : colors.muted;
    return SizedBox(
      width: 30,
      height: 11,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final bar in _bars)
            Container(
              width: 2.6,
              height: 11 * bar,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.active});

  final bool active;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _LiveDot old) {
    super.didUpdateWidget(old);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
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
    final color = widget.active ? colors.success : colors.muted;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final glow = widget.active ? 0.25 + 0.35 * _controller.value : 0.2;
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: glow),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}
